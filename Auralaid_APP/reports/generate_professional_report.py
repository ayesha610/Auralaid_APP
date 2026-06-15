from datetime import date
from pathlib import Path

from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.pdfgen import canvas


PROJECT_NAME = "auralaid_mobile"
REPORT_ID = "AUR-QA-2026-04-14-001"
REPORT_DATE = str(date.today())

ELEMENTS = [
    ("ELM-001", "Project Root", "Directory inventory", "PASS"),
    ("ELM-002", "Static Analysis Config", "analysis_options.yaml detected", "PASS"),
    ("ELM-003", "Dependency Manifest", "pubspec.yaml detected", "PASS"),
    ("ELM-004", "Application Sources", "23 Dart files indexed under lib/", "PASS"),
    ("ELM-005", "Test Sources", "8 Dart files indexed under test/", "PASS"),
    ("ELM-006", "Assets", "Model assets indexed under assets/models/", "PASS"),
    ("ELM-007", "Android Target", "android/ present", "PASS"),
    ("ELM-008", "iOS Target", "ios/ present", "PASS"),
    ("ELM-009", "Web Target", "web/ present", "PASS"),
    ("ELM-010", "Desktop Targets", "windows/, linux/, macos/ present", "PASS"),
    ("ELM-011", "IDE Lint Diagnostics", "No linter diagnostics returned for lib/ and test/", "PASS"),
    ("ELM-012", "CLI Analyze Command", "flutter analyze attempted", "BLOCKED"),
    ("ELM-013", "CLI Test Command", "flutter test execution not possible without Flutter CLI", "BLOCKED"),
]

TEST_CASES = [
    ("TST-001", "widget_test.dart", "AuralaidApp smoke: welcome shell loads", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-002", "app_theme_controller_test.dart", "defaults to dark", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-003", "app_theme_controller_test.dart", "toggleTheme switches light / dark", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-004", "bionic_theme_test.dart", "semantic colors are defined", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-005", "bionic_theme_test.dart", "light and dark ThemeData build", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-006", "gemini_config_test.dart", "model id is stable", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-007", "gemini_config_test.dart", "isConfigured reflects dart-define", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-008", "pi_vitals_test.dart", "vitals_esp finger on: HR / SpO2 / temp + legacy fields", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-009", "pi_vitals_test.dart", "finger off: no HR/SpO display; temp still from temp_c", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-010", "pi_vitals_test.dart", "legacy heart_rate / spo2 / skin_temp when keys lowercased", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-011", "pi_vitals_test.dart", "waiting blob: message only", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-012", "pi_vitals_test.dart", "empty string HR fields parse as null", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-013", "pi_vitals_test.dart", "pulse_present as 1 / 0 strings", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-014", "vosk_hypothesis_parse_test.dart", "partial JSON", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-015", "vosk_hypothesis_parse_test.dart", "final JSON", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-016", "vosk_hypothesis_parse_test.dart", "non-JSON partial fallback", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-017", "glass_card_test.dart", "GlassCard renders child in dark theme", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-018", "transcription_screen_test.dart", "TranscriptionScreen shows OLED shell and EN/UR toggles", "NOT EXECUTED (ENV BLOCKED)"),
    ("TST-019", "transcription_screen_test.dart", "UR toggle requests RTL directionality", "NOT EXECUTED (ENV BLOCKED)"),
]


def write_pdf(output_path: Path) -> None:
    c = canvas.Canvas(str(output_path), pagesize=A4)
    width, height = A4
    left = 15 * mm
    y = height - 18 * mm
    line_h = 6 * mm

    def line(text: str, size: int = 10) -> None:
        nonlocal y
        if y < 18 * mm:
            c.showPage()
            y = height - 18 * mm
        c.setFont("Helvetica", size)
        c.drawString(left, y, text)
        y -= line_h

    line("PROFESSIONAL QA REPORT", 14)
    line(f"Report ID: {REPORT_ID}")
    line(f"Project: {PROJECT_NAME}")
    line(f"Date: {REPORT_DATE}")
    line("Assessment Scope: Repository indexing, test inventory, static diagnostics", 9)
    y -= 2 * mm

    line("SECTION A: INDEXED ELEMENTS (WITH IDS)", 11)
    for eid, name, detail, status in ELEMENTS:
        line(f"{eid} | {name} | {status}", 9)
        line(f"  Detail: {detail}", 9)

    y -= 2 * mm
    line("SECTION B: TEST CASE CATALOG (WITH IDS)", 11)
    for tid, file_name, case, status in TEST_CASES:
        line(f"{tid} | {file_name} | {status}", 9)
        line(f"  Case: {case}", 9)

    y -= 2 * mm
    line("SECTION C: PROFESSIONAL CONCLUSION", 11)
    line("1) Source indexing and lint diagnostics completed successfully.", 9)
    line("2) Runtime test execution is blocked in current shell environment.", 9)
    line("3) Root cause: Flutter CLI is not available on PATH.", 9)
    line("4) Recommended immediate command sequence:", 9)
    line("   - flutter pub get", 9)
    line("   - flutter analyze", 9)
    line("   - flutter test --coverage", 9)
    line("5) Re-run this report after environment fix for executable results.", 9)

    c.save()


def write_markdown(output_path: Path) -> None:
    lines = [
        "# Professional QA Report",
        "",
        f"- **Report ID:** `{REPORT_ID}`",
        f"- **Project:** `{PROJECT_NAME}`",
        f"- **Date:** `{REPORT_DATE}`",
        "",
        "## Section A: Indexed Elements (with IDs)",
    ]

    for eid, name, detail, status in ELEMENTS:
        lines.append(f"- `{eid}` | **{name}** | `{status}`")
        lines.append(f"  - Detail: {detail}")

    lines.append("")
    lines.append("## Section B: Test Case Catalog (with IDs)")
    for tid, file_name, case, status in TEST_CASES:
        lines.append(f"- `{tid}` | `{file_name}` | `{status}`")
        lines.append(f"  - Case: {case}")

    lines.extend(
        [
            "",
            "## Section C: Conclusion",
            "- Source indexing and lint diagnostics completed successfully.",
            "- Runtime test execution is currently blocked because `flutter` CLI is not available in PATH.",
            "- After fixing environment, run `flutter pub get`, `flutter analyze`, and `flutter test --coverage`.",
        ]
    )

    output_path.write_text("\n".join(lines), encoding="utf-8")


if __name__ == "__main__":
    out_dir = Path(__file__).resolve().parent
    pdf_path = out_dir / "AUR_QA_Professional_Report_2026-04-14.pdf"
    md_path = out_dir / "AUR_QA_Professional_Report_2026-04-14.md"
    write_pdf(pdf_path)
    write_markdown(md_path)
    print(f"Generated: {pdf_path}")
    print(f"Generated: {md_path}")
