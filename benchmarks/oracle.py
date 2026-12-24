"""A second calculation of the amounts in worked_cases.json, written from the statutes.

It shares no code with the Lean modules and it does not read them. Amounts come from the records of
the official documents in reviews/. Fractions are exact, dates use `datetime`, and hours are handed
out one half-hour at a time, so an error of method in Lean is unlikely to be repeated here.

It is a test instrument. It covers the inputs of the benchmark and nothing else, and nobody should
use it to calculate. The conventions that no text fixes are the ones the Lean modules document:
truncation of the monthly tax, half-up rounding in severance, years of 365 days.
"""
import json
import re
from calendar import monthrange
from datetime import date
from fractions import Fraction
from pathlib import Path

REVIEWS = Path(__file__).resolve().parent.parent / "reviews"
_values = {s["id"]: s.get("verified_values", {}) for s in json.loads(
    (REVIEWS / "liquidacion_laboral/sources_manifest.json").read_text("utf8"))["external_sources"]}
_quotes = {q["id"]: q["quote"] for q in json.loads(
    (REVIEWS / "kernel_2027_evidence.json").read_text("utf8"))["dof_quotes"]}
TARIFF = _values["dof_anexo8_rmf_2026_art96"]["tarifa_mensual_art96_centavos_bps"]
UMA = _values["dof_uma_2026"]["uma_daily_centavos"]
WAGE = {
    2026: {z: _values["conasami_smg_2026"][f"smg_{k}_daily_centavos"] for z, k in (("general", "general"), ("frontera_norte", "zlfn"))},
    2027: {z: _values["conasami_smg_2027"][f"smg_{k}_daily_centavos"] for z, k in (("general", "general"), ("frontera_norte", "zlfn"))},
}


def half_up(x: Fraction) -> int:
    return int((2 * x + 1) // 2)


def monthly_tax(base: int) -> Fraction:
    """LISR Art. 96: fixed fee of the bracket plus the rate on the excess over its lower limit."""
    bracket = max((b for b in TARIFF if b["limite_inferior"] <= base), key=lambda b: b["limite_inferior"], default=None)
    if bracket is None:
        return Fraction(0)
    return bracket["cuota_fija"] + Fraction((base - bracket["limite_inferior"]) * bracket["tasa_bps"], 10000)


def isr_payroll_2026(gross_monthly_cents, subsidy_eligible=True, month=None):
    limit, credit = 1149266, half_up(Fraction(1502, 10000) * 356622)
    tax = int(monthly_tax(gross_monthly_cents))
    subsidy = credit if subsidy_eligible and gross_monthly_cents <= limit else 0
    withheld = max(tax - subsidy, 0)
    return {
        "isr_before_subsidy_cents": tax, "subsidy_credit_cents": subsidy,
        "isr_withheld_cents": withheld, "net_pay_cents": gross_monthly_cents - withheld,
        "effective_rate_bps": withheld * 10000 // gross_monthly_cents,
    }


def _table(quote):
    return {int(y): 2 * int(h) for y, h in re.findall(r"\b(20\d\d) (\d{1,2})\b", _quotes[quote])}


def week(year, hours, shift, redistribute, double_band):
    """One reading: (ordinary, double, triple, beyond), in half-hours."""
    daily = {"diurna": 16, "nocturna": 14, "mixta": 15}[shift]
    weekly = _table("lft_transitorio_segundo_table")[year]
    ordinary = [h if redistribute else min(h, daily) for h in hours]
    overtime = [h - o for h, o in zip(hours, ordinary)]
    # Hours over the weekly limit are the last ones worked.
    day = len(hours) - 1
    while sum(ordinary) > weekly:
        if ordinary[day] == 0:
            day -= 1
        else:
            ordinary[day] -= 1
            overtime[day] += 1
    double = triple = beyond = 0
    days_used = set()
    for day, amount in enumerate(overtime):
        today = 0
        for _ in range(amount):
            may_use_day = day in days_used or len(days_used) < 4
            if may_use_day and today < 8 and double < double_band:
                double, today = double + 1, today + 1
                days_used.add(day)
            elif triple < 8:
                triple += 1
            else:
                beyond += 1
    return sum(ordinary), double, triple, beyond


def jornada_2027(year, shift="diurna", art_58_agreement=False, daily_half_hours=None,
                 weekly_half_hours=None, days_worked=6):
    hours = daily_half_hours or [
        weekly_half_hours // days_worked + (d < weekly_half_hours % days_worked) for d in range(days_worked)]
    bands = {"transitorio_cuarto_figure": _table("lft_transitorio_cuarto_table")[year], "art_66_twelve_hours": 24}
    out, index = {}, 0
    for redistribute in ([False, True] if art_58_agreement else [False]):
        for name, band in bands.items():
            ordinary, double, triple, beyond = week(year, hours, shift, redistribute, band)
            total = double + triple + beyond
            row = {
                "art_68_reading": name, "ordinary_half_hours": ordinary, "overtime_half_hours": total,
                "double_half_hours": double, "triple_half_hours": triple, "beyond_art_68_half_hours": beyond,
                "overtime_pay_in_half_hour_wages": None if beyond else 2 * double + 3 * triple,
                "over_transition_figure": total > bands["transitorio_cuarto_figure"],
                "over_constitutional_limit": total > 24,
            }
            out |= {f"readings.{index}.{k}": v for k, v in row.items()}
            index += 1
    return out


def add_months(d: date, months: int) -> date:
    year, month = divmod(d.year * 12 + d.month - 1 + months, 12)
    return date(year, month + 1, min(d.day, monthrange(year, month + 1)[1]))


def vacation_days(year_of_service: int) -> int:
    """LFT Art. 76: 12 days, two more each year up to 20, then two more for every five years."""
    if year_of_service <= 5:
        return 10 + 2 * max(year_of_service, 1)
    return 20 + 2 * ((year_of_service - 1) // 5)


def liquidacion_laboral(separation, zone, daily_salary_cents, hire_date, separation_date,
                        aguinaldo_days=15, prima_vacacional_bps=2500, pending_vacation_days=0,
                        pending_wages_cents=0, fixed_daily_benefits_cents=0, twenty_days_per_year=False,
                        back_pay_months=None, back_pay_monthly_salary_cents=None):
    hire, end = date.fromisoformat(hire_date), date.fromisoformat(separation_date)
    wage, resignation = WAGE[end.year][zone], separation == "renuncia_voluntaria"
    years = 0
    while add_months(hire, 12 * (years + 1)) <= end and (
            (end.month, end.day) >= (hire.month, hire.day) or years + 1 < end.year - hire.year):
        years += 1
    since = (end - add_months(hire, 12 * years)).days
    this_year = min((end - max(hire, date(end.year, 1, 1))).days + 1, 365)
    service = years + Fraction(since, 365)
    premium = Fraction(prima_vacacional_bps, 10000)
    vacation = vacation_days(years + 1)
    sdi = half_up(daily_salary_cents * (1 + Fraction(aguinaldo_days, 365) + vacation * premium / 365)) + fixed_daily_benefits_cents
    ninety = 0 if resignation else 90 * sdi
    twenty = half_up(20 * sdi * service) if twenty_days_per_year and not resignation else 0
    base = min(max(daily_salary_cents, wage), 2 * wage)
    seniority = 0 if resignation and years < 15 else half_up(12 * base * service)
    aguinaldo = half_up(Fraction(daily_salary_cents * aguinaldo_days * this_year, 365))
    rest = daily_salary_cents * pending_vacation_days + half_up(Fraction(daily_salary_cents * vacation * since, 365))
    rest_premium = half_up(rest * premium)
    final_pay = pending_wages_cents + aguinaldo + rest + rest_premium
    severance = ninety + twenty + seniority
    # LISR Art. 93 frs. XIII and XIV, 95 and 96.
    over_six_months = add_months(hire, 12 * years + 6) < end
    exempt = min(severance, 90 * UMA * (years + over_six_months))
    taxed = severance - exempt
    monthly = 30 * daily_salary_cents
    if taxed == 0:
        severance_tax = 0
    elif taxed < monthly:
        severance_tax = half_up(monthly_tax(taxed))
    else:
        rate = half_up(Fraction(half_up(monthly_tax(monthly)) * 10000, monthly))
        severance_tax = half_up(Fraction(taxed * rate, 10000))
    taxed_final = pending_wages_cents + rest + max(aguinaldo - 30 * UMA, 0) + max(rest_premium - 15 * UMA, 0)
    final_tax = half_up(monthly_tax(taxed_final))
    out = {
        "tenure.complete_years": years, "tenure.days_since_anniversary": since,
        "tenure.days_in_calendar_year": this_year, "sdi_cents": sdi,
        "indemnizacion_90_dias_cents": ninety, "indemnizacion_20_dias_por_anio_cents": twenty,
        "prima_antiguedad.amount_cents": seniority, "prima_antiguedad.daily_base_cents": base,
        "prima_antiguedad.capped_at_two_minimum_wages": daily_salary_cents > 2 * wage,
        "aguinaldo_proporcional_cents": aguinaldo, "vacaciones.total_cents": rest,
        "prima_vacacional_cents": rest_premium, "finiquito_gross_cents": final_pay,
        "separation_gross_cents": severance, "total_gross_cents": final_pay + severance,
        "isr.separation_exempt_cents": exempt, "isr.on_finiquito_cents": final_tax,
        "isr.on_separation_cents": severance_tax,
        "total_net_estimate_cents": final_pay + severance - final_tax - severance_tax,
        "art_518_two_month_limit": add_months(end, 2).isoformat(),
        "art_516_one_year_limit": add_months(end, 12).isoformat(),
    }
    if back_pay_months is not None:
        wages, extra = back_pay_monthly_salary_cents, max(back_pay_months - 12, 0)
        balance = 15 * wages
        for _ in range(extra):
            balance += balance * 2 // 100
        first = min(back_pay_months, 12) * wages
        out |= {
            "back_pay.scjn_simple_interest_cents": first + extra * 15 * wages * 2 // 100,
            "back_pay.literal_compound_interest_cents": first + balance - 15 * wages,
        }
    return out


ORACLES = {f.__name__: f for f in (isr_payroll_2026, jornada_2027, liquidacion_laboral)}
