#!/usr/bin/env python3
"""Package the approved yellow-chicken artwork. Requires Pillow."""
from pathlib import Path
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
image=Image.open(ROOT/'branding/nestlink-icon.png').convert('RGB')
# Android's adaptive icon, header and splash use the hand-made chicken_cutout.png instead.
image.resize((1024,1024),Image.Resampling.LANCZOS).save(ROOT/'ios/App/Assets.xcassets/AppIcon.appiconset/AppIcon.png')
print('Updated the iOS app icon')
