"""Write the one-page guide, docs/og-models-with-an-ai-assistant.pdf. Change the text here, then:

    uv run --no-project --with reportlab python scripts/make_guide.py
"""
from pathlib import Path

from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import mm
from reportlab.lib import colors
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle

OUT = str(Path(__file__).resolve().parent.parent / "docs" / "og-models-with-an-ai-assistant.pdf")
INK = colors.HexColor("#1F2937")
MUTED = colors.HexColor("#6B7280")
ACCENT = colors.HexColor("#0F6E56")
BOX = colors.HexColor("#F3F4F6")

title = ParagraphStyle("t", fontName="Helvetica-Bold", fontSize=20, leading=24, textColor=INK, spaceAfter=4)
sub = ParagraphStyle("s", fontName="Helvetica", fontSize=11, leading=15, textColor=MUTED, spaceAfter=14)
step = ParagraphStyle("h", fontName="Helvetica-Bold", fontSize=13, leading=17, textColor=ACCENT, spaceBefore=10, spaceAfter=4)
body = ParagraphStyle("b", fontName="Helvetica", fontSize=11, leading=15, textColor=INK, spaceAfter=3)
code = ParagraphStyle("c", fontName="Courier", fontSize=8.6, leading=11, textColor=INK)
small = ParagraphStyle("sm", fontName="Helvetica", fontSize=9.5, leading=13, textColor=MUTED)


def cmd(label, text):
    t = Table([[Paragraph(f"<b>{label}</b>", body)], [Paragraph(text, code)]], colWidths=[170 * mm])
    t.setStyle(TableStyle([("BACKGROUND", (0, 1), (-1, 1), BOX),
                           ("LEFTPADDING", (0, 0), (-1, -1), 6), ("RIGHTPADDING", (0, 0), (-1, -1), 6),
                           ("TOPPADDING", (0, 1), (-1, 1), 6), ("BOTTOMPADDING", (0, 1), (-1, 1), 6),
                           ("TOPPADDING", (0, 0), (-1, 0), 2), ("BOTTOMPADDING", (0, 0), (-1, 0), 2)]))
    return t


s = []
s.append(Paragraph("Run OG country models with an AI assistant", title))
s.append(Paragraph("Before you start: Codex installed and signed in, internet, 3 GB of free space, laptop plugged in with sleep turned off.", sub))

s.append(Paragraph("1. Open a terminal", step))
s.append(Paragraph("Windows: press the Windows key, type <b>PowerShell</b>, press Enter.<br/>"
                   "Mac: press Cmd+Space, type <b>Terminal</b>, press Enter.", body))

s.append(Paragraph("2. Paste one line, press Enter", step))
s.append(cmd("Windows", "irm https://raw.githubusercontent.com/EAPD-DRB/Model-tools/main/scripts/get.ps1 | iex"))
s.append(Spacer(1, 4))
s.append(cmd("Mac", "curl -fsSL https://raw.githubusercontent.com/EAPD-DRB/Model-tools/main/scripts/get.sh | sh"))
s.append(Spacer(1, 4))
s.append(Paragraph("When it asks <b>Work folder?</b>, press Enter. Wait for <b>Ready</b>.<br/>"
                   "Mac: if a window offers to install developer tools, click <b>Install</b> and wait.", body))

s.append(Paragraph("3. Open the work folder in Codex", step))
s.append(Paragraph("Open the Codex app and open the folder <b>og-work</b> in your home folder "
                   "(Windows: <font face='Courier'>C:\\Users\\&lt;you&gt;\\og-work</font>). Start a new chat there.", body))

s.append(Paragraph("4. Ask in plain words", step))
for q in ["Install OG-PHL.",
          "Run the OG-PHL baseline.",
          "Make a scenario where the corporate income tax rate is 5 points higher, and run it.",
          "Compare it with the baseline in a table and a chart, and explain the results."]:
    s.append(Paragraph(f"\u2022&nbsp;&nbsp;\u201c{q}\u201d", body))
s.append(Spacer(1, 2))
s.append(Paragraph("A model run can take 10 to 20 minutes. When the assistant asks to run the model outside the "
                   "sandbox, approve. For Ethiopia, use OG-ETH.", body))

s.append(Paragraph("Where things are", step))
s.append(Paragraph("<b>og-work/OG-PHL</b> is the model. The assistant installs and updates it.<br/>"
                   "<b>og-work/runs</b> is your work: one folder per scenario, with its script and results.", body))

s.append(Paragraph("If something goes wrong", step))
s.append(Paragraph("Ask the assistant what happened. Or paste the line from step 2 again: it is safe and repairs the setup.", body))

doc = SimpleDocTemplate(OUT, pagesize=A4, leftMargin=20 * mm, rightMargin=20 * mm, topMargin=18 * mm, bottomMargin=16 * mm, invariant=1,
                        title="Run OG country models with an AI assistant")
doc.build(s)
print(OUT)
