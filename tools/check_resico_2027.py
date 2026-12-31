"""Recompute every exported field with decimal arithmetic and the tables read from the pinned DOF quotes.

Usage: lake env lean --run tools/ExportResico.lean | python3 tools/check_resico_2027.py
"""
import hashlib
import json
import re
import sys
from decimal import Decimal as D, ROUND_HALF_UP
from pathlib import Path

record = json.loads(
    (Path(__file__).resolve().parents[1] / "reviews/cases/resico_2027.json").read_text("utf8")
)
quotes = {q["id"]: q for q in record["quotes"]}
CENT = D("0.01")


def nearest(x):
    return D(x).quantize(CENT, rounding=ROUND_HALF_UP)


def text(key):
    quote = quotes[key]
    if hashlib.sha256(quote["text"].encode()).hexdigest() != quote["sha256"]:
        raise ValueError("Quote changed: " + key)
    return quote["text"]


def table(key):
    """The bounds in pesos and the rates, as the DOF prints them."""
    rows = re.findall(r"Hasta ([\d,]+\.\d\d)\s+(\d\.\d\d)%", text(key))
    if len(rows) != 5:
        raise ValueError("Unexpected table: " + key)
    return [(D(bound.replace(",", "")), D(rate)) for bound, rate in rows]


def percent(key, pattern):
    return D(re.search(pattern, text(key))[1]) / 100


MONTH, QUARTER, YEAR = map(table, ("lisr_113e_tabla", "rmf_3_13_35", "lisr_113f_tabla"))
CAP = YEAR[-1][0]
OPTION = percent("lif_25_xviii_p1", r"tasa del (\d+) por ciento")
GENERAL = percent("liva_1o", r"tasa del (\d+)%")
ISR_WITHHELD = percent("lisr_113j", r"tasa del ([\d.]+)%")
if "dos terceras partes" not in text("rliva_3_i") or "actividad empresarial" not in text("liva_14_ultimo") or "cinco millones de pesos" not in text("lisr_113e_p3"):
    raise ValueError("Unexpected rule")


def rate(rows, income):
    return next(r for bound, r in rows if income <= bound)


def reference(income, expenses, pm, services, zero, exempt, pmOther):
    income, expenses, zero, exempt = (D(x) / 100 for x in (income, expenses, zero, exempt))
    share, shareOther = D(pm) / 10000, D(pmOther) / 10000
    taxed, total = income + zero, income + zero + exempt
    # Simulate the year: the regime applies to a month unless the cap was exceeded before it.
    months = sum(total * before <= CAP for before in range(12))
    charged16, credit = nearest(income * GENERAL), nearest(expenses * GENERAL)
    fromPm = nearest(income * share)
    withheld = nearest(fromPm * GENERAL * 2 / 3) if services else D(0)
    balance = charged16 - credit - withheld
    due16, favor16 = max(balance, D(0)), max(-balance, D(0))
    charged7 = nearest(taxed * OPTION)
    due7, excess7 = max(charged7 - withheld, D(0)), max(withheld - charged7, D(0))
    gain = balance - due7
    save7, save16 = max(gain, D(0)), max(-gain, D(0))
    # The comparison if the IVA withheld above the 7% were recovered: each tax before any withholding.
    recovered = charged16 - credit - charged7
    recover7, recover16 = max(recovered, D(0)), max(-recovered, D(0))
    save7Year, save16Year = save7 * months, save16 * months
    breakEven = nearest(max(charged16 - withheld - due7, D(0)) / GENERAL)
    monthly = rate(MONTH, total)
    isr = nearest(total * monthly / 100)
    isrWithheld = nearest(nearest(income * share + (zero + exempt) * shareOther) * ISR_WITHHELD)
    isrDue, isrFavor = max(isr - isrWithheld, D(0)), max(isrWithheld - isr, D(0))
    # A quarter over five million is already outside the table. The last bracket stands in for it.
    quarterly = rate(QUARTER, min(total * 3, CAP))
    quarterIsr = nearest(total * 3 * quarterly / 100)
    isrYear = isr * months
    cents = {k: v * 100 for k, v in locals().items() if isinstance(v, D)}
    # Rates are percentages in the tables and basis points in the program.
    return {**cents, "rate": monthly * 100, "quarterRate": quarterly * 100, "months": months}


def main():
    data = json.load(sys.stdin)
    keys = [name for name, _ in data["rules"]]
    if len(set(keys)) != 27 or len(data["cases"]) < 590 or data["limit"] != CAP * 100:
        raise ValueError("Incomplete RESICO export")
    for args, row in data["cases"]:
        expected = reference(**dict(zip(data["inputs"], args, strict=True)))
        for key, actual in zip(keys, row, strict=True):
            if actual != expected[key]:
                raise ValueError(f"{args} {key}: got {actual}, expected {expected[key]}")
    print(f"Decimal comparison passed for {len(data['cases'])} cases x {len(keys)} fields")


if __name__ == "__main__":
    main()
