"""
Extract blast passport fields from PDF bytes using a local or cloud LLM.
Returns (fields_dict, confidence_score).
"""

import base64
import json
import re

import httpx

from ..config import settings

_SYSTEM_PROMPT = """You are an expert at extracting structured data from blast passport (БВР паспорт) documents.
Extract the following fields and return ONLY valid JSON:
{
  "target_p80_mm": <float or null>,
  "hole_diameter_mm": <float or null>,
  "hole_depth_m": <float or null>,
  "burden_m": <float or null>,
  "spacing_m": <float or null>,
  "specific_charge_kg_m3": <float or null>,
  "explosive_type": <string or null>,
  "date": <"YYYY-MM-DD" or null>
}
If a field is not found, use null. Do not include any explanation."""


def extract_fields(pdf_bytes: bytes) -> tuple[dict, float]:
    provider = settings.llm_provider

    if provider == "ollama":
        return _extract_ollama(pdf_bytes)
    elif provider == "openai":
        return _extract_openai(pdf_bytes)
    elif provider == "anthropic":
        return _extract_anthropic(pdf_bytes)
    else:
        raise ValueError(f"unknown llm_provider: {provider}")


def _extract_ollama(pdf_bytes: bytes) -> tuple[dict, float]:
    # Ollama vision: send base64-encoded first page image
    # For MVP: send raw bytes as base64 and rely on model's PDF handling
    b64 = base64.b64encode(pdf_bytes).decode()
    payload = {
        "model": "llama3",
        "prompt": _SYSTEM_PROMPT + "\n\nDocument (base64 PDF):\n" + b64[:4000],
        "stream": False,
    }
    resp = httpx.post(f"{settings.ollama_url}/api/generate", json=payload, timeout=60.0)
    resp.raise_for_status()
    text = resp.json().get("response", "")
    return _parse_response(text)


def _pdf_first_page_png(pdf_bytes: bytes) -> bytes:
    """Render first page of PDF to PNG bytes for vision API."""
    import pypdfium2 as pdfium
    import io
    doc = pdfium.PdfDocument(pdf_bytes)
    page = doc[0]
    bitmap = page.render(scale=2.0)  # 2x scale for better OCR quality
    pil_image = bitmap.to_pil()
    buf = io.BytesIO()
    pil_image.save(buf, format="PNG")
    return buf.getvalue()


def _extract_openai(pdf_bytes: bytes) -> tuple[dict, float]:
    import openai
    client = openai.OpenAI(api_key=settings.openai_api_key)
    # OpenAI Vision does not accept PDF — convert first page to PNG
    png_bytes = _pdf_first_page_png(pdf_bytes)
    b64 = base64.b64encode(png_bytes).decode()
    response = client.chat.completions.create(
        model="gpt-4o",
        messages=[
            {"role": "system", "content": _SYSTEM_PROMPT},
            {
                "role": "user",
                "content": [
                    {"type": "text", "text": "Extract fields from this blast passport:"},
                    {"type": "image_url", "image_url": {"url": f"data:image/png;base64,{b64}"}},
                ],
            },
        ],
        max_tokens=512,
    )
    text = response.choices[0].message.content or ""
    return _parse_response(text)


def _extract_anthropic(pdf_bytes: bytes) -> tuple[dict, float]:
    import anthropic
    client = anthropic.Anthropic(api_key=settings.anthropic_api_key)
    b64 = base64.b64encode(pdf_bytes).decode()
    response = client.messages.create(
        model="claude-opus-4-7",
        max_tokens=512,
        system=_SYSTEM_PROMPT,
        messages=[
            {
                "role": "user",
                "content": [
                    {
                        "type": "document",
                        "source": {"type": "base64", "media_type": "application/pdf", "data": b64},
                    },
                    {"type": "text", "text": "Extract the blast passport fields as JSON."},
                ],
            }
        ],
    )
    text = response.content[0].text if response.content else ""
    return _parse_response(text)


def _parse_response(text: str) -> tuple[dict, float]:
    match = re.search(r"\{.*\}", text, re.DOTALL)
    if not match:
        return {}, 0.0

    try:
        fields = json.loads(match.group())
    except json.JSONDecodeError:
        return {}, 0.0

    # confidence: fraction of non-null fields out of 8 expected
    expected = {"target_p80_mm", "hole_diameter_mm", "hole_depth_m", "burden_m",
                "spacing_m", "specific_charge_kg_m3", "explosive_type", "date"}
    filled = sum(1 for k in expected if fields.get(k) is not None)
    confidence = round(filled / len(expected), 2)

    return fields, confidence
