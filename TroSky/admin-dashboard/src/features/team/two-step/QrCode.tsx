import qrcode from 'qrcode-generator'
import { useMemo } from 'react'

const QUIET_ZONE = 4

/**
 * ``text`` as a QR code, drawn black on white in both themes (scanners need
 * the contrast), with the quiet zone the standard asks for.
 */
export function QrCode({
  text,
  label,
  size = 192,
}: {
  text: string
  label: string
  size?: number
}) {
  const { count, path } = useMemo(() => {
    const code = qrcode(0, 'M')
    code.addData(text)
    code.make()
    const modules = code.getModuleCount()
    let drawn = ''
    for (let row = 0; row < modules; row += 1) {
      for (let col = 0; col < modules; col += 1) {
        if (code.isDark(row, col)) drawn += `M${col + QUIET_ZONE} ${row + QUIET_ZONE}h1v1h-1z`
      }
    }
    return { count: modules + QUIET_ZONE * 2, path: drawn }
  }, [text])
  return (
    <svg
      role="img"
      aria-label={label}
      viewBox={`0 0 ${count} ${count}`}
      width={size}
      height={size}
      shapeRendering="crispEdges"
      className="rounded-md border"
    >
      <rect width={count} height={count} fill="#ffffff" />
      <path d={path} fill="#000000" />
    </svg>
  )
}
