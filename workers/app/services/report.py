"""Generate PDF and CSV reports for a BlastEvent."""

import csv
import io
from datetime import datetime


def generate_pdf(
    blast_event: dict,
    metrics: dict,
    passport: dict | None,
    target_p80: float | None,
    recommendations: list[dict],
) -> bytes:
    from reportlab.lib import colors
    from reportlab.lib.pagesizes import A4
    from reportlab.lib.styles import getSampleStyleSheet
    from reportlab.lib.units import cm
    from reportlab.platypus import (
        Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle
    )

    buf = io.BytesIO()
    doc = SimpleDocTemplate(buf, pagesize=A4,
                            leftMargin=2*cm, rightMargin=2*cm,
                            topMargin=2*cm, bottomMargin=2*cm)
    styles = getSampleStyleSheet()
    story = []

    story.append(Paragraph("Blast Fragmentation Analysis Report", styles["Title"]))
    story.append(Spacer(1, 0.5*cm))

    event_id = blast_event.get("id", "—") if blast_event else "—"
    blast_date = str(blast_event.get("blast_date", "—")) if blast_event else "—"
    story.append(Paragraph(f"Event ID: {event_id}", styles["Normal"]))
    story.append(Paragraph(f"Blast date: {blast_date}", styles["Normal"]))
    story.append(Paragraph(f"Generated: {datetime.utcnow().strftime('%Y-%m-%d %H:%M UTC')}", styles["Normal"]))
    story.append(Spacer(1, 0.5*cm))

    # Fragment metrics table
    p80_target_str = f"{target_p80:.0f} mm" if target_p80 else "—"
    data = [
        ["Metric", "Value"],
        ["P20", f"{metrics['p20_mm']:.1f} mm"],
        ["P50 (median)", f"{metrics['p50_mm']:.1f} mm"],
        ["P80 (actual)", f"{metrics['p80_mm']:.1f} mm"],
        ["P80 (target)", p80_target_str],
        ["Occluded fraction", f"{metrics['occluded_fraction']*100:.1f}%"],
    ]
    if metrics.get("rosin_rammler_params"):
        rr = metrics["rosin_rammler_params"]
        data.append(["Rosin-Rammler d'", f"{rr['d_prime']:.1f} mm"])
        data.append(["Rosin-Rammler n", f"{rr['n']:.3f}"])

    tbl = Table(data, colWidths=[8*cm, 8*cm])
    tbl.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.darkblue),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.whitesmoke, colors.white]),
        ("GRID", (0, 0), (-1, -1), 0.5, colors.grey),
        ("ALIGN", (1, 0), (1, -1), "RIGHT"),
    ]))
    story.append(tbl)
    story.append(Spacer(1, 0.5*cm))

    # Recommendations
    if recommendations:
        story.append(Paragraph("Recommendations", styles["Heading2"]))
        for rec in recommendations:
            story.append(Paragraph(f"• {rec['message']}", styles["Normal"]))

    doc.build(story)
    return buf.getvalue()


def generate_csv(masks: list[dict], sizes_mm: list[float]) -> bytes:
    buf = io.StringIO()
    writer = csv.writer(buf)
    writer.writerow(["fragment_id", "size_mm", "area_px", "confidence", "bbox_x1", "bbox_y1", "bbox_x2", "bbox_y2"])
    for i, (mask, size_mm) in enumerate(zip(masks, sizes_mm)):
        bbox = mask.get("bbox", [0, 0, 0, 0])
        writer.writerow([
            i + 1,
            round(size_mm, 2),
            round(mask.get("area_px", 0), 1),
            round(mask.get("confidence", 0), 4),
            *[round(v, 1) for v in bbox],
        ])
    return buf.getvalue().encode("utf-8")
