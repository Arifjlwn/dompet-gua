import os

os.makedirs("assets/logos", exist_ok=True)

LOGOS = {
    "bca": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <circle cx="20" cy="20" r="18" fill="#0052A5"/>
  <path d="M9 15C13 9 27 9 31 15" stroke="#FFFFFF" stroke-width="2.6" fill="none" stroke-linecap="round"/>
  <path d="M9 25C13 31 27 31 31 25" stroke="#FFFFFF" stroke-width="2.6" fill="none" stroke-linecap="round"/>
  <ellipse cx="20" cy="20" rx="13" ry="5.5" stroke="#38BDF8" stroke-width="2.2" fill="none"/>
  <ellipse cx="20" cy="20" rx="5.5" ry="13" stroke="#FFFFFF" stroke-width="2.2" fill="none"/>
</svg>''',
    "flazz": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#0052A5"/>
  <path d="M6 26C13 15 24 13 34 15" stroke="#38BDF8" stroke-width="3.5" fill="none" stroke-linecap="round"/>
  <path d="M8 31C15 22 25 20 34 22" stroke="#FFFFFF" stroke-width="3" fill="none" stroke-linecap="round"/>
  <circle cx="29" cy="11" r="3" fill="#FACC15"/>
</svg>''',
    "blu": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="12" fill="#00A8E8"/>
  <path d="M14 9V25C14 28.5 16.8 31 20.5 31C24.2 31 27 28.2 27 24.5C27 20.8 24.2 18 20.5 18C18.2 18 16.2 19 14 20.8" stroke="#FFFFFF" stroke-width="3.8" fill="none" stroke-linecap="round"/>
</svg>''',
    "mandiri": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#003D79"/>
  <path d="M5 24C12 13 24 11 35 16C26 17 17 21 11 29Z" fill="#FDB813"/>
  <path d="M11 30C18 22 27 20 36 23C28 25 21 28 16 33Z" fill="#38BDF8"/>
</svg>''',
    "emoney": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#003D79"/>
  <path d="M6 23C13 13 24 11 34 15C25 16 17 20 12 28Z" fill="#FDB813"/>
  <path d="M13 29C19 22 27 20 35 23" stroke="#38BDF8" stroke-width="3" fill="none" stroke-linecap="round"/>
</svg>''',
    "seabank": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="11" fill="#FF5722"/>
  <path d="M27 13C27 10.5 23.8 9 20 9C15.8 9 13 11.2 13 14.2C13 17.5 16.5 18.8 20.5 19.8C24.8 20.8 28 22.3 28 25.8C28 29.2 24.5 31.2 19.8 31.2C15.5 31.2 12.5 29.3 12 26.5" stroke="#FFFFFF" stroke-width="3.8" fill="none" stroke-linecap="round"/>
</svg>''',
    "shopeepay": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="11" fill="#EE4D2D"/>
  <path d="M15 14V12C15 9.2 17.2 7 20 7C22.8 7 25 9.2 25 12V14" stroke="#FFFFFF" stroke-width="2.6" fill="none"/>
  <rect x="10" y="14" width="20" height="19" rx="4" fill="#FFFFFF"/>
  <path d="M23.5 18.5C23.5 17.2 21.8 16.5 20 16.5C18 16.5 16.8 17.5 16.8 18.8C16.8 20.3 18.5 20.9 20.3 21.4C22.3 22 23.8 22.7 23.8 24.4C23.8 26 22.1 27 19.9 27C17.9 27 16.5 26.1 16.2 24.8" stroke="#EE4D2D" stroke-width="2.5" fill="none" stroke-linecap="round"/>
</svg>''',
    "spaylater": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="11" fill="#EE4D2D"/>
  <path d="M22 8L12 22H20L18 32L28 18H20L22 8Z" fill="#FDE047"/>
</svg>''',
    "bni": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#006677"/>
  <path d="M22 8L10 23H19V32L30 17H21V8Z" fill="#F15A22"/>
</svg>''',
    "tapcash": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#F15A22"/>
  <circle cx="20" cy="20" r="11" stroke="#FFFFFF" stroke-width="3" fill="none"/>
  <circle cx="20" cy="20" r="5" fill="#006677"/>
</svg>''',
    "bri": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#00529C"/>
  <rect x="9" y="10" width="9" height="20" rx="2" stroke="#FFFFFF" stroke-width="2.5" fill="none"/>
  <line x1="9" y1="20" x2="18" y2="20" stroke="#FFFFFF" stroke-width="2.5"/>
  <rect x="22" y="10" width="9" height="11" rx="2" stroke="#FFFFFF" stroke-width="2.5" fill="none"/>
  <line x1="22" y1="21" x2="31" y2="30" stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="round"/>
  <line x1="22" y1="21" x2="22" y2="30" stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="round"/>
</svg>''',
    "brizzi": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#00529C"/>
  <path d="M12 12L21 20L12 28" stroke="#38BDF8" stroke-width="3.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M20 12L29 20L20 28" stroke="#FFFFFF" stroke-width="3.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''',
    "jago": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <circle cx="20" cy="20" r="18" fill="#FACC15"/>
  <path d="M23 11V23.5C23 27.2 20.5 29.5 17 29.5C14.3 29.5 12.5 28 12 25.8" stroke="#4C1D95" stroke-width="4.2" fill="none" stroke-linecap="round"/>
</svg>''',
    "ovo": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <circle cx="20" cy="20" r="18" fill="#4C2A85"/>
  <circle cx="20" cy="20" r="10.5" stroke="#FFFFFF" stroke-width="4.5" fill="none"/>
</svg>''',
    "gopay": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <circle cx="20" cy="20" r="18" fill="#00AED6"/>
  <circle cx="20" cy="20" r="11" stroke="#FFFFFF" stroke-width="3.2" fill="none"/>
  <circle cx="20" cy="20" r="4.5" fill="#FFFFFF"/>
</svg>''',
    "dana": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <circle cx="20" cy="20" r="18" fill="#118EEA"/>
  <path d="M9 17C14 13 20 13 25 17C28 19.5 30 19.5 32 18V23C30 24.5 28 24.5 25 22C20 18 14 18 9 22Z" fill="#FFFFFF"/>
</svg>''',
    "bsi": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#00A39D"/>
  <polygon points="26,8 28,13 33,13 29,16 30.5,21 26,18 21.5,21 23,16 19,13 24,13" fill="#FDB813"/>
  <path d="M10 26C14 21 22 21 28 26C22 31 14 31 10 26Z" fill="#FFFFFF"/>
</svg>''',
    "cimb": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#EC1C24"/>
  <polygon points="12,11 23,11 30,20 23,29 12,29 19,20" fill="#FFFFFF"/>
</svg>''',
    "kredivo": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#00AEEF"/>
  <polygon points="12,10 12,30 22,20" fill="#FFFFFF"/>
  <polygon points="28,10 18,20 28,30" fill="#F7941D"/>
</svg>''',
    "akulaku": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#E60012"/>
  <path d="M12 30L20 10L28 30" stroke="#FFFFFF" stroke-width="4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
  <line x1="15" y1="23" x2="25" y2="23" stroke="#FFFFFF" stroke-width="3.2" stroke-linecap="round"/>
</svg>''',
    "visa": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#1A1F71"/>
  <polygon points="9,13 15,13 19,27 25,13 30,13 21,30 16,30" fill="#FFFFFF"/>
  <polygon points="8,13 14,13 15,16 9,16" fill="#F79E1B"/>
</svg>''',
    "mastercard": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="10" fill="#1E293B"/>
  <circle cx="16" cy="20" r="9" fill="#EB001B"/>
  <circle cx="24" cy="20" r="9" fill="#F79E1B" fill-opacity="0.88"/>
</svg>''',
    "spinjam": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="11" fill="#F97316"/>
  <circle cx="20" cy="20" r="11" stroke="#FFFFFF" stroke-width="2.6" fill="none"/>
  <path d="M22.5 15.5C22.5 14.2 21.3 13.5 19.8 13.5C18.2 13.5 17.2 14.3 17.2 15.5C17.2 16.8 18.5 17.3 20.1 17.7C21.8 18.2 23 18.8 23 20.3C23 21.7 21.7 22.6 19.8 22.6C18.1 22.6 17 21.8 16.8 20.6" stroke="#FDE047" stroke-width="2.4" fill="none" stroke-linecap="round"/>
  <line x1="20" y1="11.5" x2="20" y2="24.5" stroke="#FDE047" stroke-width="2" stroke-linecap="round"/>
</svg>''',
    "seabank_pinjam": '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
  <rect width="40" height="40" rx="11" fill="#EA580C"/>
  <path d="M11 24L18 17L23 21L30 13" stroke="#FDE047" stroke-width="3.2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
  <polyline points="24,13 30,13 30,19" stroke="#FDE047" stroke-width="3.2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''',
}

for name, svg in LOGOS.items():
    with open(f"assets/logos/{name}.svg", "w") as f:
        f.write(svg.strip() + "\n")

print(f"Berhasil generate {len(LOGOS)} logo SVG ke assets/logos/")