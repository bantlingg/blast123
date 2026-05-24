"""Create minimal launcher icons for Android Flutter app."""
from PIL import Image, ImageDraw, ImageFont
import os

sizes = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}

base_dir = "flutter-app/android/app/src/main/res"

for dir_name, size in sizes.items():
    path = os.path.join(base_dir, dir_name)
    os.makedirs(path, exist_ok=True)

    # Create a simple blast/explosion icon
    img = Image.new("RGBA", (size, size), (30, 100, 180, 255))  # Blue background
    draw = ImageDraw.Draw(img)

    # Draw a simple "B" for Blast
    margin = size // 8
    center = size // 2

    # White circle
    draw.ellipse([margin, margin, size-margin, size-margin], fill=(255, 255, 255, 230))

    # Blue "B" letter
    font_size = int(size * 0.55)
    try:
        font = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", font_size)
    except Exception:
        font = ImageFont.load_default()

    text = "B"
    bbox = draw.textbbox((0, 0), text, font=font)
    text_w = bbox[2] - bbox[0]
    text_h = bbox[3] - bbox[1]
    x = (size - text_w) // 2 - bbox[0]
    y = (size - text_h) // 2 - bbox[1]
    draw.text((x, y), text, font=font, fill=(30, 100, 180, 255))

    icon_path = os.path.join(path, "ic_launcher.png")
    img.save(icon_path, "PNG")
    print(f"Created: {icon_path} ({size}x{size}px)")

print("All icons created!")
