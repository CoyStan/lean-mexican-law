"""Recompute monthly and per-payment fields independently with decimal arithmetic and reviewed tables.

Usage: lake env lean --run tools/ExportNomina.lean | python3 tools/check_nomina_2027.py
"""
import calendar
import json
import sys
from decimal import Decimal as D, ROUND_HALF_UP
from pathlib import Path

reviews = Path(__file__).resolve().parents[1] / "reviews"
record = json.loads((reviews / "cases/nomina_2027.json").read_text())["sources"]
sources = json.loads((reviews / "liquidacion_laboral/sources_manifest.json").read_text())
params = {s["id"]: s["verified_values"] for s in sources["external_sources"]}
tariff = params["dof_anexo8_rmf_2026_art96"]["tarifa_mensual_art96_centavos_bps"]


def nearest(x):
    return int(D(x).quantize(D("1"), rounding=ROUND_HALF_UP))


def reference(monthly, years, border, month, umaDay, risk, stateRate, payMode, sundays, restDays):
    days = calendar.monthrange(2027, month)[1]
    zone = "zlfn" if border else "general"
    minimum = params["conasami_smg_2027"]["smg_" + zone + "_daily_centavos"]
    equivalent = int(D(params["conasami_prensa_2027"]["smg_" + zone + "_monthly_equiv_mxn"]) * 100)
    gross = [monthly, minimum * days, equivalent][payMode]
    daily_contract = D(minimum) if payMode else D(monthly) / 30
    minimumDaily = int(daily_contract == minimum)
    daily = nearest(daily_contract)
    vacation = [12, 14, 16, 18, 20][years] if years < 5 else 20 + 2 * (years // 5)
    integrated = nearest(daily * (1 + (15 + D("0.25") * vacation) / 365))
    uma = params["dof_uma_2026"]["uma_daily_centavos"] if month == 1 else umaDay
    umaM = nearest(uma * D("30.4"))
    sbc = min(integrated, 25 * uma)
    base = sbc * days
    excess = max(0, base - 3 * uma * days)
    # LFT 71 and 75, LISR 93 I and XIV. One day at a time, from the text of each article.
    sundayPay = nearest(sum(D(daily) * 25 / 100 for _ in range(sundays)))
    sundayExempt = min(sundayPay, uma * sundays)
    sundayTaxed = sundayPay - sundayExempt
    restPay = sum(daily + daily for _ in range(restDays))
    restExempt = restPay if minimumDaily else sum(min(daily, 5 * uma) for _ in range(restDays))
    restTaxed = restPay - restExempt
    taxable = gross + sundayTaxed + restTaxed
    total = gross + sundayPay + restPay
    # LISR 96 exempts whoever earns only the minimum: nothing taxed on top of it.
    minimumOnly = int(minimumDaily and taxable == gross)
    t = next(t for t in reversed(tariff) if t["limite_inferior"] <= taxable)
    lower, fee, marginal = t["limite_inferior"], t["cuota_fija"], t["tasa_bps"]
    tariffTax = nearest(fee + (taxable - lower) * D(marginal) / 10000)
    tax = 0 if minimumOnly else tariffTax
    decree = record["subsidio"]
    subRate = decree["january_bps" if month == 1 else "ordinary_bps"]
    quota = nearest(umaM * D(subRate) / 10000)
    available = 0 if taxable > decree["limit_centavos"] else quota
    isr = max(0, tax - available)
    credit = tax - isr
    wExcess = nearest(excess * D("0.004"))
    wCash, wMedical, wLife, wCev = [nearest(base * D(p) / 100) for p in ("0.25","0.375","0.625","1.125")]
    worker = wExcess + wCash + wMedical + wLife + wCev
    imss = 0 if minimumDaily else worker
    absorbed = worker - imss
    net = total - (isr + imss)
    fixed = nearest(uma * days * D("0.204"))
    pExcess = nearest(excess * D("0.011"))
    pCash, pMedical, pLife, daycare, retirement, housing = [
        nearest(base * D(p) / 100) for p in ("0.70","1.05","1.75","1","2","5")
    ]
    occupational = nearest(base * D(risk) / 10**7)
    band = 0 if sbc == minimum else 1 + sum(D(sbc)/uma > x for x in (1.5, 2, 2.5, 3, 3.5, 4))
    cevRate = record["cev_2027_per_100000"][band]
    pCev = nearest(base * D(cevRate) / 100000)
    employer = sum((fixed, pExcess, pCash, pMedical, pLife, daycare, retirement, occupational, pCev, absorbed))
    state = nearest(total * D(stateRate) / 10000)
    cost = total + housing + state + employer
    return locals()


def verify_periods(data):
    names = [name for name, _ in data["rules"]]
    payments = 0
    for (contract, month, span, weekday, sundays, restDays), ledger in data["cases"]:
        receipt = reference(contract, 0, 0, month, 12200, 54355, 0, 0, sundays, restDays)
        dates = calendar.Calendar().itermonthdates(2027, month)
        count = (sum(d.month == month and d.isoweekday() == weekday for d in dates)
                 if span == 7 else 30 // span)
        if count != len(ledger):
            raise ValueError("Wrong number of payments")
        monthly = D(receipt["umaM"]) * receipt["subRate"] / 10000
        accGross = accIsr = accCredit = accQuota = allocated = accPaid = 0
        for index, (_, actual) in enumerate(ledger, 1):
            gross = (nearest(D(contract) * 7 / 30) if span == 7 else
                     nearest(D(contract) * index / count) - accPaid)
            accPaid += gross
            # Sundays and rest days are settled in the last payment of the month.
            closes = index == count
            taxable = gross + closes * (receipt["sundayTaxed"] + receipt["restTaxed"])
            total = gross + closes * (receipt["sundayPay"] + receipt["restPay"])
            accGross += taxable
            imss = nearest(D(receipt["imss"]) * index / count) - allocated
            allocated += imss
            lower, _, fee, marginal = next(
                row for row in record["period_tariffs"][str(span)]
                if row[0] <= taxable and (row[1] is None or taxable <= row[1])
            )
            tax = (0 if receipt["minimumOnly"] else
                   nearest(fee + D(taxable - lower) * marginal / 10000))
            prorated = nearest(monthly / D("30.4") * span)
            eligible = accGross <= record["subsidio"]["limit_centavos"]
            quota = min(nearest(monthly) - accQuota, prorated) if eligible else 0
            accQuota = accQuota + quota if eligible else 0
            credit = min(tax, quota)
            reversal = 0 if eligible else accCredit
            accCredit = accCredit + credit if eligible else 0
            isr = tax + reversal - credit
            accIsr += isr
            net = total - imss - isr
            expected = locals().copy()
            for key, value in zip(names, actual, strict=True):
                if value != expected[key]:
                    raise ValueError(f"{contract} {month} {span} {index} {key}: {value} != {expected[key]}")
            payments += 1
    if len(set(names)) != 18 or payments < 1098:
        raise ValueError("Incomplete period export")
    print(f"Decimal comparison passed for {payments} payments x {len(names)} fields")


def main():
    data = json.load(sys.stdin)
    verify_periods(data["periods"])
    keys = [name for name, _ in data["rules"]]
    if len(set(keys)) != 55 or len(data["cases"]) < 437:
        raise ValueError("Incomplete payroll export")
    for args, row in data["cases"]:
        expected = reference(**dict(zip(data["inputs"], args, strict=True)))
        for key, actual in zip(keys, row, strict=True):
            if actual != expected[key]:
                raise ValueError(f"{args} {key}: got {actual}, expected {expected[key]}")
    print(f"Decimal comparison passed for {len(data['cases'])} cases x {len(keys)} fields")


if __name__ == "__main__":
    main()
