import { cn } from "@/lib/cn";

type Motif = "route" | "dashboard" | "network" | "support";

/**
 * PLACEHOLDER hero illustration (listed in docs/content-needed.md): brand
 * shapes built from the route line, used until real photography is supplied.
 * Decorative only, so hidden from assistive technology. No text, numbers or
 * logos, so it can never state something untrue.
 */
export function HeroArt({ motif = "route", className }: { motif?: Motif; className?: string }) {
  return (
    <div
      data-placeholder="hero-image"
      aria-hidden
      className={cn(
        "relative aspect-6/5 w-full overflow-hidden rounded-4xl border border-(--border) bg-(--surface)",
        className,
      )}
    >
      <svg viewBox="0 0 480 400" className="absolute inset-0 size-full" preserveAspectRatio="xMidYMid slice">
        {/* Street grid */}
        <g stroke="var(--border)" strokeWidth="10" strokeLinecap="round" fill="none">
          <path d="M-20 90 L500 60" />
          <path d="M-20 250 L500 290" />
          <path d="M120 -20 L90 420" />
          <path d="M330 -20 L380 420" />
        </g>
        {motif === "route" && <RouteMotif />}
        {motif === "dashboard" && <DashboardMotif />}
        {motif === "network" && <NetworkMotif />}
        {motif === "support" && <SupportMotif />}
      </svg>
    </div>
  );
}

function Stop({ x, y, end = false }: { x: number; y: number; end?: boolean }) {
  return (
    <circle
      cx={x}
      cy={y}
      r={end ? 13 : 10}
      fill={end ? "#0E9E6D" : "var(--surface)"}
      stroke="#0E9E6D"
      strokeWidth="6"
    />
  );
}

function RouteMotif() {
  return (
    <g>
      <path
        d="M70 330 C 150 330, 140 200, 240 200 S 330 90, 410 80"
        fill="none"
        stroke="#0E9E6D"
        strokeWidth="10"
        strokeLinecap="round"
      />
      <Stop x={70} y={330} end />
      <Stop x={175} y={240} />
      <Stop x={300} y={150} />
      <Stop x={410} y={80} end />
      {/* Vehicle on the line */}
      <g transform="translate(238 176)">
        <rect x="-26" y="-18" width="52" height="36" rx="12" fill="#F4B333" />
        <rect x="-16" y="-10" width="32" height="12" rx="4" fill="#0D1F35" opacity="0.85" />
      </g>
    </g>
  );
}

function DashboardMotif() {
  return (
    <g>
      <rect
        x="60"
        y="56"
        width="360"
        height="288"
        rx="24"
        fill="var(--surface-raised)"
        stroke="var(--border)"
        strokeWidth="2"
      />
      <rect x="84" y="80" width="140" height="14" rx="7" fill="#12263B" opacity="0.5" />
      {[0, 1, 2].map((i) => (
        <rect
          key={i}
          x={84 + i * 108}
          y="112"
          width="96"
          height="64"
          rx="14"
          fill={i === 0 ? "#0E9E6D" : "var(--surface)"}
          opacity={i === 0 ? 0.9 : 1}
        />
      ))}
      {/* Bars: shape only, no values */}
      {[60, 92, 74, 110, 86, 124].map((h, i) => (
        <rect
          key={i}
          x={96 + i * 36}
          y={312 - h}
          width="22"
          height={h}
          rx="6"
          fill="#0E9E6D"
          opacity={0.35 + i * 0.1}
        />
      ))}
      <path d="M84 318 H396" stroke="var(--border)" strokeWidth="2" />
      <circle cx="372" cy="212" r="22" fill="#F4B333" />
    </g>
  );
}

function NetworkMotif() {
  const lines = [
    { d: "M40 340 C 140 320, 170 220, 240 200", color: "#0E9E6D" },
    { d: "M40 60 C 140 90, 170 180, 240 200", color: "#F4B333" },
    { d: "M440 340 C 360 300, 300 230, 240 200", color: "#12263B" },
    { d: "M440 60 C 360 110, 300 180, 240 200", color: "#0E9E6D" },
  ];
  return (
    <g>
      {lines.map((l) => (
        <path key={l.d} d={l.d} fill="none" stroke={l.color} strokeWidth="9" strokeLinecap="round" opacity="0.9" />
      ))}
      <circle cx="240" cy="200" r="34" fill="var(--surface-raised)" stroke="#0E9E6D" strokeWidth="8" />
      <circle cx="240" cy="200" r="12" fill="#0E9E6D" />
      <Stop x={40} y={340} />
      <Stop x={40} y={60} />
      <Stop x={440} y={340} />
      <Stop x={440} y={60} />
    </g>
  );
}

function SupportMotif() {
  return (
    <g>
      <rect
        x="70"
        y="80"
        width="250"
        height="110"
        rx="28"
        fill="var(--surface-raised)"
        stroke="var(--border)"
        strokeWidth="2"
      />
      <path d="M110 190 L100 226 L146 190 Z" fill="var(--surface-raised)" />
      <rect x="102" y="114" width="180" height="12" rx="6" fill="#12263B" opacity="0.45" />
      <rect x="102" y="142" width="120" height="12" rx="6" fill="#12263B" opacity="0.3" />
      <rect x="170" y="230" width="240" height="100" rx="28" fill="#0B7E57" />
      <path d="M370 330 L384 362 L334 330 Z" fill="#0B7E57" />
      <rect x="202" y="262" width="170" height="12" rx="6" fill="#ffffff" opacity="0.85" />
      <rect x="202" y="290" width="110" height="12" rx="6" fill="#ffffff" opacity="0.6" />
      <circle cx="400" cy="110" r="26" fill="#F4B333" />
    </g>
  );
}
