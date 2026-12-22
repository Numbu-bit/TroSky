import { useEffect, useRef } from 'react'

const LOGO_SVG = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 380 120" fill="none">
  <g transform="translate(8, 6)">
    <path d="M52 4 C30.46 4 13 21.46 13 43 C13 58.2 21.6 71.4 34.2 78.4 L52 104 L69.8 78.4 C82.4 71.4 91 58.2 91 43 C91 21.46 73.54 4 52 4 Z" fill="#12263B"/>
    <circle cx="52" cy="41" r="28" fill="#0E9E6D"/>
    <rect x="35" y="32" width="34" height="20" rx="3" fill="white"/>
    <rect x="37" y="29" width="30" height="5" rx="2" fill="white"/>
    <rect x="37" y="34" width="7" height="5" rx="1" fill="#0E9E6D"/>
    <rect x="46" y="34" width="7" height="5" rx="1" fill="#0E9E6D"/>
    <rect x="55" y="34" width="7" height="5" rx="1" fill="#0E9E6D"/>
    <rect x="62" y="38" width="5" height="9" rx="1" fill="#0E9E6D"/>
    <circle cx="41" cy="53" r="4" fill="#12263B"/>
    <circle cx="41" cy="53" r="2.2" fill="white"/>
    <circle cx="63" cy="53" r="4" fill="#12263B"/>
    <circle cx="63" cy="53" r="2.2" fill="white"/>
    <rect x="67" y="38" width="3" height="3" rx="1" fill="#F4B333"/>
    <path d="M26 75 Q38 68 52 70 Q66 68 78 75 L69.8 78.4 L52 104 L34.2 78.4 Z" fill="#1A3350"/>
    <path d="M32 74 Q40 66 52 68" stroke="#F4B333" stroke-width="3" stroke-linecap="round"/>
    <path d="M72 74 Q64 66 52 68" stroke="#F4B333" stroke-width="3" stroke-linecap="round"/>
    <line x1="52" y1="68" x2="52" y2="80" stroke="white" stroke-width="1.5" stroke-dasharray="3 3" stroke-linecap="round"/>
  </g>
  <text x="112" y="68" font-family="'Plus Jakarta Sans','Arial Black',sans-serif" font-weight="800" font-size="52" fill="#0E9E6D" letter-spacing="-1">Tro</text>
  <text x="197" y="68" font-family="'Plus Jakarta Sans','Arial Black',sans-serif" font-weight="800" font-size="52" fill="#12263B" letter-spacing="-1">Sky</text>
  <text x="113" y="90" font-family="'Plus Jakarta Sans',Arial,sans-serif" font-weight="600" font-size="12.5" fill="#F4B333" letter-spacing="0.3">Your Journey. On Tiine. Every Tiine.</text>
</svg>`

const ICON_SVG = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 116" fill="none">
  <path d="M50 2 C27.91 2 10 19.91 10 42 C10 57.8 19.1 71.4 32.4 78.6 L50 112 L67.6 78.6 C80.9 71.4 90 57.8 90 42 C90 19.91 72.09 2 50 2 Z" fill="#12263B"/>
  <circle cx="50" cy="40" r="28" fill="#0E9E6D"/>
  <rect x="32" y="30" width="36" height="21" rx="3.5" fill="white"/>
  <rect x="34" y="26.5" width="32" height="6" rx="2.5" fill="white"/>
  <rect x="34.5" y="32" width="7.5" height="6" rx="1.5" fill="#0E9E6D"/>
  <rect x="44" y="32" width="7.5" height="6" rx="1.5" fill="#0E9E6D"/>
  <rect x="53.5" y="32" width="7.5" height="6" rx="1.5" fill="#0E9E6D"/>
  <rect x="60" y="37" width="6" height="10" rx="1.5" fill="#0E9E6D"/>
  <rect x="66" y="36" width="3.5" height="3.5" rx="1" fill="#F4B333"/>
  <circle cx="39" cy="52" r="4.5" fill="#12263B"/>
  <circle cx="39" cy="52" r="2.5" fill="white"/>
  <circle cx="62" cy="52" r="4.5" fill="#12263B"/>
  <circle cx="62" cy="52" r="2.5" fill="white"/>
  <path d="M24 74 Q34 66 50 68 Q66 66 76 74 L67.6 78.6 L50 112 L32.4 78.6 Z" fill="#1A3350"/>
  <path d="M28 73 Q37 65 50 67" stroke="#F4B333" stroke-width="3.5" stroke-linecap="round"/>
  <path d="M72 73 Q63 65 50 67" stroke="#F4B333" stroke-width="3.5" stroke-linecap="round"/>
  <line x1="50" y1="67" x2="50" y2="82" stroke="white" stroke-width="1.8" stroke-dasharray="3.5 3.5" stroke-linecap="round"/>
</svg>`

function downloadSVG(svgString: string, filename: string) {
  const blob = new Blob([svgString], { type: 'image/svg+xml' })
  const url = URL.createObjectURL(blob)
  const a = document.createElement('a')
  a.href = url
  a.download = filename
  a.click()
  URL.revokeObjectURL(url)
}

function downloadPNG(svgString: string, filename: string, width: number, height: number) {
  const canvas = document.createElement('canvas')
  canvas.width = width * 3
  canvas.height = height * 3
  const ctx = canvas.getContext('2d')!
  ctx.scale(3, 3)
  const img = new Image()
  const blob = new Blob([svgString], { type: 'image/svg+xml' })
  const url = URL.createObjectURL(blob)
  img.onload = () => {
    ctx.drawImage(img, 0, 0, width, height)
    URL.revokeObjectURL(url)
    canvas.toBlob(b => {
      if (!b) return
      const pngUrl = URL.createObjectURL(b)
      const a = document.createElement('a')
      a.href = pngUrl
      a.download = filename
      a.click()
      URL.revokeObjectURL(pngUrl)
    }, 'image/png')
  }
  img.src = url
}

function LogoPreview({ svg, label }: { svg: string; label: string }) {
  const ref = useRef<HTMLDivElement>(null)
  useEffect(() => {
    if (ref.current) ref.current.innerHTML = svg
  }, [svg])
  return (
    <div ref={ref} aria-label={label}
      style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 24 }}
    />
  )
}

export default function LogoDownload() {
  return (
    <div style={{ minHeight: '100vh', background: '#F0F2F8', display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 24, fontFamily: 'Inter, sans-serif' }}>
      <div style={{ maxWidth: 560, width: '100%', display: 'flex', flexDirection: 'column', gap: 20 }}>
        <div>
          <h1 style={{ fontSize: 22, fontWeight: 800, color: '#12263B', marginBottom: 4 }}>TroSky Logo Downloads</h1>
          <p style={{ fontSize: 13, color: '#7A8898' }}>Click any button to download. PNG exports at 3× resolution.</p>
        </div>

        {/* Full logo */}
        <div style={{ background: 'white', borderRadius: 20, overflow: 'hidden', boxShadow: '0 4px 24px rgba(0,0,0,0.07)' }}>
          <div style={{ background: '#F8F9FB', borderBottom: '1px solid #EAEDF0', display: 'flex', alignItems: 'center', justifyContent: 'center', minHeight: 120 }}>
            <LogoPreview svg={LOGO_SVG} label="TroSky full logo" />
          </div>
          <div style={{ padding: '14px 20px', display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 10 }}>
            <div>
              <p style={{ fontSize: 14, fontWeight: 700, color: '#12263B' }}>Full Logo (horizontal)</p>
              <p style={{ fontSize: 12, color: '#A0AAB4' }}>Icon + wordmark + tagline</p>
            </div>
            <div style={{ display: 'flex', gap: 8 }}>
              <button
                onClick={() => downloadSVG(LOGO_SVG, 'trosky-logo.svg')}
                style={{ padding: '9px 18px', borderRadius: 10, background: '#F0F7F4', border: '1.5px solid rgba(14,158,109,0.25)', color: '#0B7E57', fontSize: 13, fontWeight: 700, cursor: 'pointer' }}
              >↓ SVG</button>
              <button
                onClick={() => downloadPNG(LOGO_SVG, 'trosky-logo@3x.png', 380, 120)}
                style={{ padding: '9px 18px', borderRadius: 10, background: '#0E9E6D', border: 'none', color: 'white', fontSize: 13, fontWeight: 700, cursor: 'pointer' }}
              >↓ PNG</button>
            </div>
          </div>
        </div>

        {/* Full logo — dark background */}
        <div style={{ background: 'white', borderRadius: 20, overflow: 'hidden', boxShadow: '0 4px 24px rgba(0,0,0,0.07)' }}>
          <div style={{ background: '#12263B', borderBottom: '1px solid #1A3350', display: 'flex', alignItems: 'center', justifyContent: 'center', minHeight: 120 }}>
            <LogoPreview svg={LOGO_SVG} label="TroSky logo on dark" />
          </div>
          <div style={{ padding: '14px 20px', display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 10 }}>
            <div>
              <p style={{ fontSize: 14, fontWeight: 700, color: '#12263B' }}>Full Logo (dark bg preview)</p>
              <p style={{ fontSize: 12, color: '#A0AAB4' }}>Same file — shown on navy</p>
            </div>
            <div style={{ display: 'flex', gap: 8 }}>
              <button
                onClick={() => downloadSVG(LOGO_SVG, 'trosky-logo.svg')}
                style={{ padding: '9px 18px', borderRadius: 10, background: '#F0F7F4', border: '1.5px solid rgba(14,158,109,0.25)', color: '#0B7E57', fontSize: 13, fontWeight: 700, cursor: 'pointer' }}
              >↓ SVG</button>
              <button
                onClick={() => downloadPNG(LOGO_SVG, 'trosky-logo@3x.png', 380, 120)}
                style={{ padding: '9px 18px', borderRadius: 10, background: '#0E9E6D', border: 'none', color: 'white', fontSize: 13, fontWeight: 700, cursor: 'pointer' }}
              >↓ PNG</button>
            </div>
          </div>
        </div>

        {/* Icon only */}
        <div style={{ background: 'white', borderRadius: 20, overflow: 'hidden', boxShadow: '0 4px 24px rgba(0,0,0,0.07)' }}>
          <div style={{ background: '#F8F9FB', borderBottom: '1px solid #EAEDF0', display: 'flex', alignItems: 'center', justifyContent: 'center', minHeight: 120 }}>
            <div style={{ width: 80 }}>
              <LogoPreview svg={ICON_SVG} label="TroSky icon" />
            </div>
          </div>
          <div style={{ padding: '14px 20px', display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 10 }}>
            <div>
              <p style={{ fontSize: 14, fontWeight: 700, color: '#12263B' }}>Icon Mark only</p>
              <p style={{ fontSize: 12, color: '#A0AAB4' }}>Pin mark — for app icons & favicons</p>
            </div>
            <div style={{ display: 'flex', gap: 8 }}>
              <button
                onClick={() => downloadSVG(ICON_SVG, 'trosky-icon.svg')}
                style={{ padding: '9px 18px', borderRadius: 10, background: '#F0F7F4', border: '1.5px solid rgba(14,158,109,0.25)', color: '#0B7E57', fontSize: 13, fontWeight: 700, cursor: 'pointer' }}
              >↓ SVG</button>
              <button
                onClick={() => downloadPNG(ICON_SVG, 'trosky-icon@3x.png', 100, 116)}
                style={{ padding: '9px 18px', borderRadius: 10, background: '#0E9E6D', border: 'none', color: 'white', fontSize: 13, fontWeight: 700, cursor: 'pointer' }}
              >↓ PNG</button>
            </div>
          </div>
        </div>

        <p style={{ fontSize: 11, color: '#B0BAC4', textAlign: 'center' }}>
          Switch back to the design system using the sidebar after downloading.
        </p>
      </div>
    </div>
  )
}
