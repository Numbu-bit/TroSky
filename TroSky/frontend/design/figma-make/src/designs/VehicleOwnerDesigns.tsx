import { useState, useEffect } from 'react'
import { StatusBar, HomeBar, Chip } from './Shared'

// ── Shared mini map ───────────────────────────────────────────────────────────
function OwnerMap({ height = 220 }: { height?: number }) {
  return (
    <div style={{ position: 'relative', width: '100%', height, overflow: 'hidden', flexShrink: 0 }}>
      <iframe
        src="https://www.openstreetmap.org/export/embed.html?bbox=-0.2400%2C5.5400%2C-0.1200%2C5.6500&layer=mapnik"
        style={{ width: '100%', height: '100%', border: 'none', pointerEvents: 'none', display: 'block' }}
        scrolling="no"
        title="Fleet map"
      />
      {/* Vehicle markers */}
      <svg width="100%" height="100%" viewBox={`0 0 320 ${height}`} preserveAspectRatio="xMidYMid slice"
        style={{ position: 'absolute', inset: 0, pointerEvents: 'none' }}>
        {[
          { cx: 120, cy: 80, label: 'GR-4821', color: '#0E9E6D', online: true },
          { cx: 200, cy: 130, label: 'GR-1102', color: '#0E9E6D', online: true },
          { cx: 70, cy: 160, label: 'GR-7743', color: '#F4B333', online: true },
          { cx: 260, cy: 70, label: 'GR-2295', color: '#A0AAB4', online: false },
        ].map((v, i) => (
          <g key={i}>
            {v.online && <circle cx={v.cx} cy={v.cy} r="20" fill={v.color} opacity="0.15" />}
            <circle cx={v.cx} cy={v.cy} r="13" fill={v.color} />
            <text x={v.cx} y={v.cy + 1} textAnchor="middle" dominantBaseline="middle" fontSize="12">🚌</text>
            <rect x={v.cx - 22} y={v.cy + 16} width={44} height={14} rx="4" fill="rgba(18,26,38,0.82)" />
            <text x={v.cx} y={v.cy + 24} textAnchor="middle" dominantBaseline="middle" fontSize="7.5" fill="white" fontWeight="700">{v.label}</text>
          </g>
        ))}
      </svg>
    </div>
  )
}

// ── V1: Fleet Dashboard ───────────────────────────────────────────────────────
export function V1_FleetDashboard() {
  const vehicles = [
    { plate: 'GR-4821-21', route: 'Madina → Circle', driver: 'Akosua B.', pax: 11, cap: 14, status: 'online', earn: '₵148' },
    { plate: 'GR-1102-19', route: 'Circle → Osu', driver: 'Kojo M.', pax: 8, cap: 14, status: 'online', earn: '₵96' },
    { plate: 'GR-7743-22', route: 'Osu → Airport', driver: 'Yaw A.', pax: 5, cap: 14, status: 'idle', earn: '₵42' },
    { plate: 'GR-2295-20', route: '—', driver: 'Unassigned', pax: 0, cap: 14, status: 'offline', earn: '₵0' },
  ]

  const statusColor = (s: string) => s === 'online' ? '#0E9E6D' : s === 'idle' ? '#F4B333' : '#A0AAB4'
  const statusBg = (s: string) => s === 'online' ? 'rgba(14,158,109,0.1)' : s === 'idle' ? 'rgba(244,179,51,0.1)' : 'rgba(160,170,180,0.1)'

  return (
    <div className="flex flex-col h-full" style={{ background: 'var(--bg)' }}>
      <div style={{ background: 'linear-gradient(160deg,#12263B 0%,#1F3A5A 100%)', paddingBottom: 18, paddingLeft: 18, paddingRight: 18 }}>
        <StatusBar light />
        <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between' }}>
          <div>
            <p style={{ fontSize: 11, color: 'rgba(255,255,255,0.45)', marginBottom: 3 }}>Vehicle Owner</p>
            <h2 style={{ fontSize: 20, fontWeight: 800, color: 'white', fontFamily: 'var(--heading)' }}>Emmanuel Darko</h2>
            <p style={{ fontSize: 11, color: 'rgba(255,255,255,0.5)', marginTop: 2 }}>4 vehicles · Fleet ID: TSK-OWN-0047</p>
          </div>
          <div style={{ width: 42, height: 42, borderRadius: '50%', background: 'rgba(255,255,255,0.1)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 20 }}>👨🏿‍💼</div>
        </div>
        {/* Quick stat strip */}
        <div style={{ display: 'flex', gap: 8, marginTop: 16 }}>
          {[["Today's Revenue", '₵286', '#F4B333'], ['Trips Done', '22', 'white'], ['Online', '2/4', '#0E9E6D']].map(([l, v, c]) => (
            <div key={l as string} style={{ flex: 1, background: 'rgba(255,255,255,0.07)', borderRadius: 12, padding: '10px 8px', textAlign: 'center' }}>
              <p style={{ fontSize: 17, fontWeight: 800, color: c as string, fontFamily: 'var(--heading)', lineHeight: 1 }}>{v as string}</p>
              <p style={{ fontSize: 9, color: 'rgba(255,255,255,0.45)', marginTop: 3 }}>{l as string}</p>
            </div>
          ))}
        </div>
      </div>

      <div style={{ flex: 1, overflowY: 'auto', padding: '14px 14px 24px', display: 'flex', flexDirection: 'column', gap: 12 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <p style={{ fontSize: 13, fontWeight: 700, color: 'var(--txt)', fontFamily: 'var(--heading)' }}>My Fleet</p>
          <span style={{ fontSize: 11, color: '#0E9E6D', fontWeight: 600 }}>View Map →</span>
        </div>

        {vehicles.map((v, i) => (
          <div key={i} style={{ background: 'white', borderRadius: 18, padding: '14px 14px', boxShadow: '0 2px 12px rgba(0,0,0,0.06)', border: '1px solid var(--border)' }}>
            <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', marginBottom: 10 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                <div style={{ width: 40, height: 40, borderRadius: 12, background: statusBg(v.status), display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 20 }}>🚌</div>
                <div>
                  <p style={{ fontSize: 13, fontWeight: 800, color: 'var(--ink)', fontFamily: 'var(--heading)', lineHeight: 1.2 }}>{v.plate}</p>
                  <p style={{ fontSize: 11, color: 'var(--txt-2)', marginTop: 2 }}>{v.route}</p>
                </div>
              </div>
              <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'flex-end', gap: 4 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 4, background: statusBg(v.status), borderRadius: 8, padding: '4px 8px' }}>
                  <div style={{ width: 6, height: 6, borderRadius: '50%', background: statusColor(v.status) }} />
                  <span style={{ fontSize: 10, fontWeight: 700, color: statusColor(v.status), textTransform: 'capitalize' }}>{v.status}</span>
                </div>
                <p style={{ fontSize: 14, fontWeight: 800, color: 'var(--green)', fontFamily: 'var(--heading)' }}>{v.earn}</p>
              </div>
            </div>
            <div style={{ display: 'flex', gap: 8 }}>
              <div style={{ flex: 1, background: 'var(--bg)', borderRadius: 8, padding: '6px 8px' }}>
                <p style={{ fontSize: 9, color: 'var(--txt-2)', marginBottom: 2 }}>DRIVER</p>
                <p style={{ fontSize: 11, fontWeight: 600, color: 'var(--txt)' }}>{v.driver}</p>
              </div>
              <div style={{ flex: 1, background: 'var(--bg)', borderRadius: 8, padding: '6px 8px' }}>
                <p style={{ fontSize: 9, color: 'var(--txt-2)', marginBottom: 2 }}>OCCUPANCY</p>
                <p style={{ fontSize: 11, fontWeight: 600, color: 'var(--txt)' }}>{v.pax}/{v.cap} seats</p>
              </div>
              {/* Mini fill bar */}
              <div style={{ flex: 2, background: 'var(--bg)', borderRadius: 8, padding: '6px 8px', display: 'flex', flexDirection: 'column', justifyContent: 'space-between' }}>
                <p style={{ fontSize: 9, color: 'var(--txt-2)', marginBottom: 4 }}>FILL RATE</p>
                <div style={{ height: 5, borderRadius: 3, background: 'var(--border)', overflow: 'hidden' }}>
                  <div style={{ height: '100%', borderRadius: 3, background: statusColor(v.status), width: `${(v.pax / v.cap) * 100}%`, transition: 'width 0.4s' }} />
                </div>
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* Tab bar */}
      <div style={{ display: 'flex', background: 'white', borderTop: '1px solid var(--border)', height: 60, flexShrink: 0 }}>
        {[['🏠', 'Home', true], ['🗺️', 'Track', false], ['💰', 'Earnings', false], ['🔧', 'Vehicles', false], ['👤', 'Profile', false]].map(([icon, label, active]) => (
          <div key={label as string} style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 2 }}>
            <span style={{ fontSize: 16 }}>{icon as string}</span>
            <span style={{ fontSize: 9, fontWeight: 500, color: active ? 'var(--green)' : 'var(--txt-2)' }}>{label as string}</span>
            {active && <div style={{ width: 14, height: 3, borderRadius: 2, background: 'var(--green)' }} />}
          </div>
        ))}
      </div>
      <HomeBar />
    </div>
  )
}

// ── V2: Live Fleet Tracking Map ───────────────────────────────────────────────
export function V2_FleetTracking() {
  const [selected, setSelected] = useState(0)
  const vehicles = [
    { plate: 'GR-4821', route: 'Madina → Circle', driver: 'Akosua B.', speed: '42 km/h', pax: 11, status: 'Moving', color: '#0E9E6D' },
    { plate: 'GR-1102', route: 'Circle → Osu', driver: 'Kojo M.', speed: '28 km/h', pax: 8, status: 'Moving', color: '#0E9E6D' },
    { plate: 'GR-7743', route: 'Osu → Airport', driver: 'Yaw A.', speed: '0 km/h', pax: 5, status: 'Stopped', color: '#F4B333' },
    { plate: 'GR-2295', route: 'Off duty', driver: 'Unassigned', speed: '—', pax: 0, status: 'Offline', color: '#A0AAB4' },
  ]
  const sel = vehicles[selected]

  return (
    <div className="flex flex-col h-full" style={{ background: '#0D1420' }}>
      <div style={{ padding: '0 18px', background: '#0D1420' }}>
        <StatusBar light />
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', paddingBottom: 10 }}>
          <div>
            <h2 style={{ fontSize: 18, fontWeight: 800, color: 'white', fontFamily: 'var(--heading)' }}>Live Fleet Tracker</h2>
            <p style={{ fontSize: 11, color: 'rgba(255,255,255,0.45)' }}>2 of 4 vehicles active right now</p>
          </div>
          <div style={{ display: 'flex', gap: 6 }}>
            <div style={{ background: 'rgba(14,158,109,0.2)', borderRadius: 8, padding: '5px 8px', display: 'flex', alignItems: 'center', gap: 4 }}>
              <div style={{ width: 6, height: 6, borderRadius: '50%', background: '#0E9E6D' }} />
              <span style={{ fontSize: 10, color: '#0E9E6D', fontWeight: 700 }}>LIVE</span>
            </div>
          </div>
        </div>
      </div>

      {/* Map */}
      <div style={{ position: 'relative', flex: 1 }}>
        <OwnerMap height={340} />
        <div style={{ position: 'absolute', inset: 0, background: 'linear-gradient(to bottom, transparent 60%, #0D1420 100%)', pointerEvents: 'none' }} />
      </div>

      {/* Vehicle selector strip */}
      <div style={{ padding: '0 14px 6px', display: 'flex', gap: 8, overflowX: 'auto' }}>
        {vehicles.map((v, i) => (
          <button key={i} onClick={() => setSelected(i)} style={{ flexShrink: 0, background: selected === i ? v.color : 'rgba(255,255,255,0.07)', border: selected === i ? 'none' : '1px solid rgba(255,255,255,0.1)', borderRadius: 12, padding: '7px 12px', cursor: 'pointer', transition: 'all 0.2s' }}>
            <p style={{ fontSize: 11, fontWeight: 700, color: selected === i ? 'white' : 'rgba(255,255,255,0.6)', fontFamily: 'var(--heading)' }}>{v.plate}</p>
            <p style={{ fontSize: 9, color: selected === i ? 'rgba(255,255,255,0.8)' : 'rgba(255,255,255,0.35)', marginTop: 1 }}>{v.status}</p>
          </button>
        ))}
      </div>

      {/* Selected vehicle detail card */}
      <div style={{ margin: '6px 14px 14px', background: 'rgba(255,255,255,0.07)', borderRadius: 18, padding: '14px 16px', border: `1px solid ${sel.color}40` }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: 12 }}>
          <div>
            <p style={{ fontSize: 15, fontWeight: 800, color: 'white', fontFamily: 'var(--heading)' }}>{sel.plate}</p>
            <p style={{ fontSize: 11, color: 'rgba(255,255,255,0.5)', marginTop: 2 }}>{sel.route}</p>
          </div>
          <div style={{ background: `${sel.color}22`, border: `1px solid ${sel.color}55`, borderRadius: 10, padding: '5px 10px' }}>
            <span style={{ fontSize: 11, fontWeight: 700, color: sel.color }}>{sel.status}</span>
          </div>
        </div>
        <div style={{ display: 'flex', gap: 10 }}>
          {[['Driver', sel.driver], ['Speed', sel.speed], ['Passengers', `${sel.pax}/14`]].map(([l, v]) => (
            <div key={l} style={{ flex: 1, background: 'rgba(255,255,255,0.06)', borderRadius: 10, padding: '8px 8px' }}>
              <p style={{ fontSize: 9, color: 'rgba(255,255,255,0.4)', marginBottom: 3 }}>{l.toUpperCase()}</p>
              <p style={{ fontSize: 12, fontWeight: 700, color: 'white', fontFamily: 'var(--heading)' }}>{v}</p>
            </div>
          ))}
        </div>
      </div>

      <HomeBar light />
    </div>
  )
}

// ── V3: Vehicle Detail ────────────────────────────────────────────────────────
export function V3_VehicleDetail() {
  const trips = [
    { route: 'Madina → Circle', time: '07:15', pax: 12, fare: '₵72.00', status: 'done' },
    { route: 'Circle → Madina', time: '08:45', pax: 9, fare: '₵54.00', status: 'done' },
    { route: 'Madina → Circle', time: '10:00', pax: 11, fare: '₵66.00', status: 'active' },
  ]
  return (
    <div className="flex flex-col h-full" style={{ background: 'var(--bg)' }}>
      <div style={{ background: 'linear-gradient(160deg,#1F3A5A,#12263B)', paddingBottom: 18, paddingLeft: 18, paddingRight: 18 }}>
        <StatusBar light />
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 2 }}>
          <div style={{ width: 8, height: 8, borderRadius: '50%', background: '#0E9E6D' }} />
          <span style={{ fontSize: 11, color: 'rgba(255,255,255,0.5)' }}>Online · Moving</span>
        </div>
        <h2 style={{ fontSize: 22, fontWeight: 800, color: 'white', fontFamily: 'var(--heading)' }}>GR-4821-21</h2>
        <p style={{ fontSize: 12, color: 'rgba(255,255,255,0.5)', marginTop: 2 }}>Toyota HiAce · 14 seats · Reg. 2021</p>
      </div>

      <div style={{ flex: 1, overflowY: 'auto', padding: '14px 14px', display: 'flex', flexDirection: 'column', gap: 12 }}>
        {/* Today summary */}
        <div style={{ background: 'white', borderRadius: 20, padding: '16px', boxShadow: '0 2px 12px rgba(0,0,0,0.06)' }}>
          <p style={{ fontSize: 12, fontWeight: 700, color: 'var(--txt-2)', marginBottom: 12 }}>TODAY — AUG 2, 2026</p>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 10 }}>
            {[['₵192', "Earned", '#0E9E6D'], ['3', 'Trips', '#1F6FB2'], ['32', 'Passengers', '#F4B333']].map(([v, l, c]) => (
              <div key={l} style={{ background: 'var(--bg)', borderRadius: 12, padding: '10px 8px', textAlign: 'center' }}>
                <p style={{ fontSize: 20, fontWeight: 800, color: c, fontFamily: 'var(--heading)', lineHeight: 1 }}>{v}</p>
                <p style={{ fontSize: 10, color: 'var(--txt-2)', marginTop: 3 }}>{l}</p>
              </div>
            ))}
          </div>
        </div>

        {/* Assigned driver */}
        <div style={{ background: 'white', borderRadius: 18, padding: '14px 16px', boxShadow: '0 2px 12px rgba(0,0,0,0.05)' }}>
          <p style={{ fontSize: 12, fontWeight: 700, color: 'var(--txt-2)', marginBottom: 12 }}>ASSIGNED DRIVER</p>
          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <div style={{ width: 48, height: 48, borderRadius: '50%', background: 'rgba(14,158,109,0.1)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 24 }}>👩🏿‍💼</div>
            <div style={{ flex: 1 }}>
              <p style={{ fontSize: 14, fontWeight: 700, color: 'var(--txt)', fontFamily: 'var(--heading)' }}>Akosua Boateng</p>
              <p style={{ fontSize: 11, color: 'var(--txt-2)' }}>+233 024 553 7712 · ⭐ 4.9</p>
            </div>
            <div style={{ display: 'flex', gap: 6 }}>
              <div style={{ width: 32, height: 32, borderRadius: 10, background: 'rgba(14,158,109,0.1)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 14 }}>📞</div>
              <div style={{ width: 32, height: 32, borderRadius: 10, background: 'rgba(31,111,178,0.1)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 14 }}>💬</div>
            </div>
          </div>
        </div>

        {/* Live location */}
        <div style={{ background: 'white', borderRadius: 18, overflow: 'hidden', boxShadow: '0 2px 12px rgba(0,0,0,0.05)' }}>
          <OwnerMap height={120} />
          <div style={{ padding: '10px 14px', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
            <div>
              <p style={{ fontSize: 12, fontWeight: 600, color: 'var(--txt)' }}>Kwame Nkrumah Ave, near Circle</p>
              <p style={{ fontSize: 10, color: 'var(--txt-2)' }}>Last updated: just now · 42 km/h</p>
            </div>
            <span style={{ fontSize: 11, color: '#0E9E6D', fontWeight: 600 }}>Full Map</span>
          </div>
        </div>

        {/* Trip log */}
        <div style={{ background: 'white', borderRadius: 18, padding: '14px 16px', boxShadow: '0 2px 12px rgba(0,0,0,0.05)' }}>
          <p style={{ fontSize: 12, fontWeight: 700, color: 'var(--txt-2)', marginBottom: 12 }}>TODAY'S TRIPS</p>
          {trips.map((t, i) => (
            <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 10, paddingTop: 10, paddingBottom: 10, borderTop: i > 0 ? '1px solid var(--border)' : 'none' }}>
              <div style={{ width: 34, height: 34, borderRadius: 10, background: t.status === 'active' ? 'rgba(14,158,109,0.1)' : 'var(--bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 16, flexShrink: 0 }}>🚌</div>
              <div style={{ flex: 1 }}>
                <p style={{ fontSize: 12, fontWeight: 600, color: 'var(--txt)' }}>{t.route}</p>
                <p style={{ fontSize: 10, color: 'var(--txt-2)' }}>{t.time} · {t.pax} passengers</p>
              </div>
              <div style={{ textAlign: 'right' }}>
                <p style={{ fontSize: 13, fontWeight: 700, color: 'var(--green)', fontFamily: 'var(--heading)' }}>{t.fare}</p>
                <Chip color={t.status === 'active' ? 'green' : 'blue'} label={t.status === 'active' ? '🔴 Live' : '✓ Done'} />
              </div>
            </div>
          ))}
        </div>

        {/* Vehicle info */}
        <div style={{ background: 'white', borderRadius: 18, padding: '14px 16px', boxShadow: '0 2px 12px rgba(0,0,0,0.05)' }}>
          <p style={{ fontSize: 12, fontWeight: 700, color: 'var(--txt-2)', marginBottom: 12 }}>VEHICLE INFO</p>
          {[['Make & Model', 'Toyota HiAce Minibus'], ['Year', '2021'], ['Plate', 'GR-4821-21'], ['Capacity', '14 passengers'], ['Mileage', '48,320 km'], ['Next Service', 'Sep 15, 2026']].map(([k, v], i) => (
            <div key={k} style={{ display: 'flex', justifyContent: 'space-between', paddingTop: 8, paddingBottom: 8, borderTop: i > 0 ? '1px solid var(--border)' : 'none' }}>
              <span style={{ fontSize: 12, color: 'var(--txt-2)' }}>{k}</span>
              <span style={{ fontSize: 12, fontWeight: 600, color: 'var(--txt)' }}>{v}</span>
            </div>
          ))}
        </div>
      </div>
      <HomeBar />
    </div>
  )
}

// ── V4: Earnings per Vehicle ──────────────────────────────────────────────────
export function V4_OwnerEarnings() {
  const [period, setPeriod] = useState<'daily' | 'weekly' | 'monthly'>('weekly')
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
  const data: Record<string, number[][]> = {
    daily: [[62,48,80,74,90,55,40],[44,56,38,61,52,72,30],[28,20,35,42,30,60,20],[0,0,0,0,0,0,0]],
    weekly: [[186,210,145,230,195,280,168],[140,168,120,190,160,220,130],[80,95,65,110,90,140,75],[0,0,0,0,0,0,0]],
    monthly: [[820,940,760,1050],[640,720,580,840],[380,420,310,480],[0,0,0,0]],
  }
  const labels: Record<string, string[]> = {
    daily: ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'],
    weekly: ['W27','W28','W29','W30','W31','W32','W33'],
    monthly: ['May','Jun','Jul','Aug'],
  }
  const plates = ['GR-4821', 'GR-1102', 'GR-7743', 'GR-2295']
  const colors = ['#0E9E6D', '#1F6FB2', '#F4B333', '#A0AAB4']
  const cols = data[period]
  const lbs = labels[period]
  const totals = plates.map((_, i) => cols[i].reduce((a, b) => a + b, 0))
  const grandTotal = totals.reduce((a, b) => a + b, 0)
  const maxBar = Math.max(...cols[0])

  return (
    <div className="flex flex-col h-full" style={{ background: 'var(--bg)' }}>
      <div style={{ background: 'linear-gradient(135deg,#0B7E57,#0E9E6D)', paddingBottom: 20, paddingLeft: 18, paddingRight: 18 }}>
        <StatusBar light />
        <h2 style={{ fontSize: 22, fontWeight: 800, color: 'white', fontFamily: 'var(--heading)' }}>Fleet Earnings</h2>
        <p style={{ fontSize: 12, color: 'rgba(255,255,255,0.65)', marginTop: 2 }}>All vehicles combined</p>
      </div>

      <div style={{ flex: 1, overflowY: 'auto', padding: '0 14px 24px' }}>
        {/* Total card */}
        <div style={{ background: 'linear-gradient(135deg,#12263B,#1F3A5A)', borderRadius: 20, padding: '18px', marginTop: -12, marginBottom: 14, boxShadow: '0 8px 24px rgba(18,38,59,0.25)' }}>
          <p style={{ fontSize: 12, color: 'rgba(255,255,255,0.5)', marginBottom: 4 }}>Total Fleet Revenue</p>
          <p style={{ fontSize: 38, fontWeight: 800, color: '#F4B333', fontFamily: 'var(--heading)', lineHeight: 1, marginBottom: 4 }}>₵{grandTotal.toLocaleString()}</p>
          <p style={{ fontSize: 11, color: 'rgba(255,255,255,0.4)', marginBottom: 14 }}>{period === 'daily' ? 'Today' : period === 'weekly' ? 'This week' : 'This month'}</p>
          {/* Period tabs */}
          <div style={{ display: 'flex', gap: 6, background: 'rgba(255,255,255,0.07)', borderRadius: 12, padding: 3 }}>
            {(['daily','weekly','monthly'] as const).map(p => (
              <button key={p} onClick={() => setPeriod(p)} style={{ flex: 1, padding: '6px 0', borderRadius: 9, fontSize: 11, fontWeight: 600, border: 'none', cursor: 'pointer', background: period === p ? 'white' : 'transparent', color: period === p ? '#12263B' : 'rgba(255,255,255,0.5)', transition: 'all 0.2s', textTransform: 'capitalize' }}>{p}</button>
            ))}
          </div>
        </div>

        {/* Bar chart */}
        <div style={{ background: 'white', borderRadius: 20, padding: '16px', marginBottom: 14, boxShadow: '0 2px 12px rgba(0,0,0,0.05)' }}>
          <p style={{ fontSize: 13, fontWeight: 700, color: 'var(--txt)', fontFamily: 'var(--heading)', marginBottom: 14 }}>GR-4821 · Primary Vehicle</p>
          <div style={{ display: 'flex', alignItems: 'flex-end', gap: 6, height: 90 }}>
            {cols[0].map((v, i) => (
              <div key={i} style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 5 }}>
                <div style={{ width: '100%', borderRadius: '5px 5px 0 0', background: '#0E9E6D', height: `${(v / maxBar) * 72}px`, minHeight: 4, transition: 'height 0.4s' }} />
                <span style={{ fontSize: 9, color: 'var(--txt-2)', fontWeight: 500 }}>{lbs[i]}</span>
              </div>
            ))}
          </div>
        </div>

        {/* Per-vehicle breakdown */}
        <div style={{ background: 'white', borderRadius: 20, padding: '16px', marginBottom: 14, boxShadow: '0 2px 12px rgba(0,0,0,0.05)' }}>
          <p style={{ fontSize: 13, fontWeight: 700, color: 'var(--txt)', fontFamily: 'var(--heading)', marginBottom: 14 }}>Revenue by Vehicle</p>
          {plates.map((plate, i) => (
            <div key={plate} style={{ display: 'flex', alignItems: 'center', gap: 10, paddingTop: 10, paddingBottom: 10, borderTop: i > 0 ? '1px solid var(--border)' : 'none' }}>
              <div style={{ width: 8, height: 8, borderRadius: '50%', background: colors[i], flexShrink: 0 }} />
              <div style={{ flex: 1 }}>
                <p style={{ fontSize: 12, fontWeight: 600, color: 'var(--txt)' }}>{plate}</p>
                <div style={{ height: 4, borderRadius: 2, background: 'var(--border)', marginTop: 4, overflow: 'hidden' }}>
                  <div style={{ height: '100%', borderRadius: 2, background: colors[i], width: `${grandTotal > 0 ? (totals[i] / grandTotal) * 100 : 0}%`, transition: 'width 0.4s' }} />
                </div>
              </div>
              <p style={{ fontSize: 13, fontWeight: 700, color: 'var(--ink)', fontFamily: 'var(--heading)', width: 60, textAlign: 'right' }}>₵{totals[i].toLocaleString()}</p>
            </div>
          ))}
        </div>

        {/* Payout summary */}
        <div style={{ background: 'white', borderRadius: 18, padding: '14px 16px', boxShadow: '0 2px 12px rgba(0,0,0,0.05)' }}>
          <p style={{ fontSize: 12, fontWeight: 700, color: 'var(--txt-2)', marginBottom: 12 }}>PAYOUT BREAKDOWN</p>
          {[['Gross Revenue', `₵${grandTotal.toLocaleString()}`, 'var(--txt)'],['TroSky Platform Fee (8%)', `-₵${Math.round(grandTotal * 0.08).toLocaleString()}`, 'var(--red)'],['Driver Share (30%)', `-₵${Math.round(grandTotal * 0.30).toLocaleString()}`, '#1F6FB2'],['Your Net Earnings', `₵${Math.round(grandTotal * 0.62).toLocaleString()}`, '#0E9E6D']].map(([l, v, c], i) => (
            <div key={l} style={{ display: 'flex', justifyContent: 'space-between', paddingTop: 9, paddingBottom: 9, borderTop: i > 0 ? '1px solid var(--border)' : 'none' }}>
              <span style={{ fontSize: 12, color: 'var(--txt-2)' }}>{l}</span>
              <span style={{ fontSize: 13, fontWeight: 700, color: c as string }}>{v}</span>
            </div>
          ))}
        </div>
      </div>
      <HomeBar />
    </div>
  )
}

// ── V5: Driver Management ─────────────────────────────────────────────────────
export function V5_DriverManagement() {
  const drivers = [
    { name: 'Akosua Boateng', plate: 'GR-4821-21', phone: '+233 024 553 7712', trips: 312, rating: 4.9, status: 'active', since: 'Mar 2025' },
    { name: 'Kojo Mensah', plate: 'GR-1102-19', phone: '+233 054 721 8830', trips: 248, rating: 4.7, status: 'active', since: 'Jun 2025' },
    { name: 'Yaw Acheampong', plate: 'GR-7743-22', phone: '+233 027 334 6610', trips: 189, rating: 4.8, status: 'idle', since: 'Nov 2025' },
    { name: 'Unassigned', plate: 'GR-2295-20', phone: '—', trips: 0, rating: 0, status: 'vacant', since: '—' },
  ]
  return (
    <div className="flex flex-col h-full" style={{ background: 'var(--bg)' }}>
      <div style={{ background: 'linear-gradient(160deg,#1F3A5A,#12263B)', paddingBottom: 18, paddingLeft: 18, paddingRight: 18 }}>
        <StatusBar light />
        <h2 style={{ fontSize: 22, fontWeight: 800, color: 'white', fontFamily: 'var(--heading)' }}>Driver Management</h2>
        <p style={{ fontSize: 12, color: 'rgba(255,255,255,0.5)', marginTop: 2 }}>Drivers assigned to your fleet</p>
      </div>

      <div style={{ flex: 1, overflowY: 'auto', padding: '14px 14px 24px', display: 'flex', flexDirection: 'column', gap: 12 }}>
        {drivers.map((d, i) => {
          const sc = d.status === 'active' ? '#0E9E6D' : d.status === 'idle' ? '#F4B333' : '#E23D3D'
          const sb = d.status === 'active' ? 'rgba(14,158,109,0.1)' : d.status === 'idle' ? 'rgba(244,179,51,0.1)' : 'rgba(226,61,61,0.08)'
          return (
            <div key={i} style={{ background: 'white', borderRadius: 18, padding: '14px 14px', boxShadow: '0 2px 12px rgba(0,0,0,0.06)', border: '1px solid var(--border)' }}>
              <div style={{ display: 'flex', alignItems: 'flex-start', gap: 12, marginBottom: d.status !== 'vacant' ? 12 : 0 }}>
                <div style={{ width: 46, height: 46, borderRadius: '50%', background: d.status !== 'vacant' ? 'rgba(14,158,109,0.1)' : 'var(--bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 22, flexShrink: 0 }}>{d.status !== 'vacant' ? '👷🏿' : '➕'}</div>
                <div style={{ flex: 1 }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 6, marginBottom: 2 }}>
                    <p style={{ fontSize: 14, fontWeight: 700, color: 'var(--txt)', fontFamily: 'var(--heading)' }}>{d.name}</p>
                    {d.status !== 'vacant' && <span style={{ fontSize: 10, fontWeight: 700, color: sc, background: sb, borderRadius: 6, padding: '2px 6px', textTransform: 'capitalize' }}>{d.status}</span>}
                  </div>
                  <p style={{ fontSize: 11, color: 'var(--txt-2)' }}>{d.plate}{d.phone !== '—' ? ` · ${d.phone}` : ''}</p>
                </div>
                {d.status === 'vacant' && (
                  <button style={{ padding: '7px 14px', borderRadius: 10, background: 'var(--green)', border: 'none', color: 'white', fontSize: 11, fontWeight: 700, cursor: 'pointer', flexShrink: 0 }}>Assign Driver</button>
                )}
              </div>
              {d.status !== 'vacant' && (
                <div style={{ display: 'flex', gap: 8 }}>
                  {[['Trips', d.trips.toString()], ['Rating', d.rating > 0 ? `⭐ ${d.rating}` : '—'], ['Since', d.since]].map(([l, v]) => (
                    <div key={l} style={{ flex: 1, background: 'var(--bg)', borderRadius: 8, padding: '6px 8px', textAlign: 'center' }}>
                      <p style={{ fontSize: 12, fontWeight: 700, color: 'var(--ink)', fontFamily: 'var(--heading)' }}>{v}</p>
                      <p style={{ fontSize: 9, color: 'var(--txt-2)', marginTop: 2 }}>{l}</p>
                    </div>
                  ))}
                </div>
              )}
            </div>
          )
        })}

        {/* Performance note */}
        <div style={{ background: 'rgba(14,158,109,0.06)', border: '1px solid rgba(14,158,109,0.15)', borderRadius: 14, padding: '12px 14px', display: 'flex', gap: 10 }}>
          <span style={{ fontSize: 18 }}>📊</span>
          <div>
            <p style={{ fontSize: 12, fontWeight: 600, color: '#0B7E57' }}>Fleet avg. rating: ⭐ 4.8</p>
            <p style={{ fontSize: 11, color: '#0B7E57', opacity: 0.75, marginTop: 2, lineHeight: 1.4 }}>Your drivers are performing in the top 15% of TroSky fleet operators.</p>
          </div>
        </div>
      </div>
      <HomeBar />
    </div>
  )
}

// ── V6: Maintenance & Alerts ──────────────────────────────────────────────────
export function V6_Maintenance() {
  const alerts = [
    { plate: 'GR-4821-21', type: 'Service Due', msg: 'Engine oil change overdue by 320 km', severity: 'high', icon: '🔴' },
    { plate: 'GR-1102-19', type: 'Insurance', msg: 'Policy expires in 12 days — Aug 14, 2026', severity: 'high', icon: '🔴' },
    { plate: 'GR-7743-22', type: 'Tyre Check', msg: 'Front tyres reported worn by driver', severity: 'medium', icon: '🟡' },
    { plate: 'GR-4821-21', type: 'Roadworthy', msg: 'Certificate renewal due Oct 2026', severity: 'low', icon: '🟢' },
  ]
  const vehicles = [
    { plate: 'GR-4821-21', mileage: '48,320', nextService: 'OVERDUE', fuel: 68, health: 74 },
    { plate: 'GR-1102-19', mileage: '36,100', nextService: 'Sep 20', fuel: 45, health: 88 },
    { plate: 'GR-7743-22', mileage: '22,840', nextService: 'Oct 05', fuel: 82, health: 81 },
    { plate: 'GR-2295-20', mileage: '61,000', nextService: 'Aug 18', fuel: 30, health: 62 },
  ]

  return (
    <div className="flex flex-col h-full" style={{ background: 'var(--bg)' }}>
      <div style={{ background: 'linear-gradient(160deg,#C12B2B,#E23D3D)', paddingBottom: 18, paddingLeft: 18, paddingRight: 18 }}>
        <StatusBar light />
        <h2 style={{ fontSize: 22, fontWeight: 800, color: 'white', fontFamily: 'var(--heading)' }}>Maintenance & Alerts</h2>
        <p style={{ fontSize: 12, color: 'rgba(255,255,255,0.7)', marginTop: 2 }}>2 urgent items need attention</p>
      </div>

      <div style={{ flex: 1, overflowY: 'auto', padding: '14px 14px 24px', display: 'flex', flexDirection: 'column', gap: 12 }}>
        {/* Alerts */}
        <p style={{ fontSize: 10, fontWeight: 700, color: 'var(--txt-2)', letterSpacing: '0.07em' }}>ACTIVE ALERTS</p>
        {alerts.map((a, i) => {
          const bg = a.severity === 'high' ? 'rgba(226,61,61,0.06)' : a.severity === 'medium' ? 'rgba(244,179,51,0.06)' : 'rgba(14,158,109,0.06)'
          const border = a.severity === 'high' ? 'rgba(226,61,61,0.2)' : a.severity === 'medium' ? 'rgba(244,179,51,0.2)' : 'rgba(14,158,109,0.15)'
          const tc = a.severity === 'high' ? '#C12B2B' : a.severity === 'medium' ? '#8A6400' : '#0B7E57'
          return (
            <div key={i} style={{ background: bg, border: `1px solid ${border}`, borderRadius: 14, padding: '12px 14px', display: 'flex', gap: 10, alignItems: 'flex-start' }}>
              <span style={{ fontSize: 16, flexShrink: 0 }}>{a.icon}</span>
              <div style={{ flex: 1 }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: 2 }}>
                  <p style={{ fontSize: 12, fontWeight: 700, color: tc }}>{a.type} · {a.plate}</p>
                </div>
                <p style={{ fontSize: 11, color: tc, opacity: 0.8, lineHeight: 1.4 }}>{a.msg}</p>
              </div>
              <button style={{ background: 'white', border: `1px solid ${border}`, borderRadius: 8, padding: '5px 10px', fontSize: 10, fontWeight: 700, color: tc, flexShrink: 0, cursor: 'pointer' }}>Fix</button>
            </div>
          )
        })}

        {/* Vehicle health cards */}
        <p style={{ fontSize: 10, fontWeight: 700, color: 'var(--txt-2)', letterSpacing: '0.07em', marginTop: 4 }}>VEHICLE HEALTH</p>
        {vehicles.map((v, i) => (
          <div key={i} style={{ background: 'white', borderRadius: 18, padding: '14px 14px', boxShadow: '0 2px 12px rgba(0,0,0,0.05)' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
              <div>
                <p style={{ fontSize: 13, fontWeight: 800, color: 'var(--ink)', fontFamily: 'var(--heading)' }}>{v.plate}</p>
                <p style={{ fontSize: 10, color: 'var(--txt-2)', marginTop: 1 }}>Mileage: {v.mileage} km · Next service: {v.nextService}</p>
              </div>
              <div style={{ textAlign: 'right' }}>
                <p style={{ fontSize: 15, fontWeight: 800, fontFamily: 'var(--heading)', color: v.health >= 80 ? '#0E9E6D' : v.health >= 65 ? '#F4B333' : '#E23D3D' }}>{v.health}%</p>
                <p style={{ fontSize: 9, color: 'var(--txt-2)' }}>HEALTH</p>
              </div>
            </div>
            <div style={{ display: 'flex', gap: 10 }}>
              <div style={{ flex: 1 }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 4 }}>
                  <span style={{ fontSize: 10, color: 'var(--txt-2)' }}>Fuel</span>
                  <span style={{ fontSize: 10, fontWeight: 600, color: v.fuel < 35 ? '#E23D3D' : 'var(--txt)' }}>{v.fuel}%</span>
                </div>
                <div style={{ height: 5, borderRadius: 3, background: 'var(--border)', overflow: 'hidden' }}>
                  <div style={{ height: '100%', borderRadius: 3, background: v.fuel < 35 ? '#E23D3D' : '#F4B333', width: `${v.fuel}%` }} />
                </div>
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 4 }}>
                  <span style={{ fontSize: 10, color: 'var(--txt-2)' }}>Health</span>
                  <span style={{ fontSize: 10, fontWeight: 600, color: v.health < 65 ? '#E23D3D' : 'var(--txt)' }}>{v.health}%</span>
                </div>
                <div style={{ height: 5, borderRadius: 3, background: 'var(--border)', overflow: 'hidden' }}>
                  <div style={{ height: '100%', borderRadius: 3, background: v.health >= 80 ? '#0E9E6D' : v.health >= 65 ? '#F4B333' : '#E23D3D', width: `${v.health}%` }} />
                </div>
              </div>
            </div>
          </div>
        ))}
      </div>
      <HomeBar />
    </div>
  )
}

// ── V7: Owner Profile & Settings ──────────────────────────────────────────────
export function V7_OwnerProfile() {
  return (
    <div className="flex flex-col h-full" style={{ background: 'var(--bg)' }}>
      <div style={{ background: 'linear-gradient(160deg,#12263B,#1F3A5A)', paddingBottom: 24, paddingLeft: 18, paddingRight: 18 }}>
        <StatusBar light />
        <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
          <div style={{ position: 'relative' }}>
            <div style={{ width: 64, height: 64, borderRadius: '50%', background: 'rgba(255,255,255,0.1)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 30, border: '2px solid rgba(255,255,255,0.15)' }}>👨🏿‍💼</div>
            <div style={{ position: 'absolute', bottom: 2, right: 2, width: 18, height: 18, borderRadius: '50%', background: '#F4B333', border: '2px solid #12263B', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
              <svg width="8" height="8" viewBox="0 0 8 8" fill="none"><path d="M1.5 4l2 2 3-3" stroke="#12263B" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round"/></svg>
            </div>
          </div>
          <div>
            <h2 style={{ fontSize: 19, fontWeight: 800, color: 'white', fontFamily: 'var(--heading)', marginBottom: 2 }}>Emmanuel Darko</h2>
            <p style={{ fontSize: 12, color: 'rgba(255,255,255,0.5)', marginBottom: 4 }}>+233 030 272 4498</p>
            <Chip color="amber" label="✓ Verified Owner" />
          </div>
        </div>
      </div>

      <div style={{ flex: 1, overflowY: 'auto', padding: '14px 14px', display: 'flex', flexDirection: 'column', gap: 12 }}>
        {/* Fleet summary */}
        <div style={{ background: 'white', borderRadius: 20, padding: '16px', boxShadow: '0 2px 12px rgba(0,0,0,0.06)' }}>
          <p style={{ fontSize: 12, fontWeight: 700, color: 'var(--txt-2)', marginBottom: 14 }}>FLEET SUMMARY</p>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            {[['4', 'Total Vehicles', '#12263B'], ['3', 'Active Drivers', '#0E9E6D'], ['₵8,240', 'This Month', '#F4B333'], ['749', 'Total Trips', '#1F6FB2']].map(([v, l, c]) => (
              <div key={l} style={{ background: 'var(--bg)', borderRadius: 12, padding: '12px 10px', textAlign: 'center' }}>
                <p style={{ fontSize: 22, fontWeight: 800, color: c, fontFamily: 'var(--heading)', lineHeight: 1 }}>{v}</p>
                <p style={{ fontSize: 10, color: 'var(--txt-2)', marginTop: 4 }}>{l}</p>
              </div>
            ))}
          </div>
        </div>

        {/* Account settings */}
        <div style={{ background: 'white', borderRadius: 18, padding: '14px 16px', boxShadow: '0 2px 12px rgba(0,0,0,0.05)' }}>
          <p style={{ fontSize: 12, fontWeight: 700, color: 'var(--txt-2)', marginBottom: 12 }}>ACCOUNT</p>
          {[['👤', 'Personal Information'], ['🏦', 'Bank & MoMo Account'], ['🔔', 'Notifications'], ['🔒', 'Security & Password'], ['📄', 'Documents & KYC']].map(([icon, label], i) => (
            <div key={label} style={{ display: 'flex', alignItems: 'center', gap: 12, paddingTop: 11, paddingBottom: 11, borderTop: i > 0 ? '1px solid var(--border)' : 'none', cursor: 'pointer' }}>
              <span style={{ fontSize: 18 }}>{icon}</span>
              <span style={{ flex: 1, fontSize: 13, color: 'var(--txt)', fontWeight: 400 }}>{label}</span>
              <svg width="16" height="16" viewBox="0 0 16 16" fill="none"><path d="M6 4l4 4-4 4" stroke="#C0C8D2" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round"/></svg>
            </div>
          ))}
        </div>

        {/* Documents */}
        <div style={{ background: 'white', borderRadius: 18, padding: '14px 16px', boxShadow: '0 2px 12px rgba(0,0,0,0.05)' }}>
          <p style={{ fontSize: 12, fontWeight: 700, color: 'var(--txt-2)', marginBottom: 12 }}>COMPLIANCE</p>
          {[["Owner's ID", 'approved'], ["Business Registration", 'approved'], ["Fleet Insurance", 'pending'], ["TroSky Partnership Agreement", 'approved']].map(([doc, status], i) => (
            <div key={doc} style={{ display: 'flex', alignItems: 'center', gap: 12, paddingTop: 10, paddingBottom: 10, borderTop: i > 0 ? '1px solid var(--border)' : 'none' }}>
              <span style={{ fontSize: 16 }}>📄</span>
              <span style={{ flex: 1, fontSize: 12, color: 'var(--txt)' }}>{doc}</span>
              <Chip color={status === 'approved' ? 'green' : 'amber'} label={status === 'approved' ? '✓ Approved' : '⏳ Pending'} />
            </div>
          ))}
        </div>

        <button style={{ width: '100%', height: 48, borderRadius: 14, background: 'rgba(226,61,61,0.07)', border: '1.5px solid rgba(226,61,61,0.2)', color: 'var(--red)', fontSize: 14, fontWeight: 700 }}>
          Sign Out
        </button>
      </div>
      <HomeBar />
    </div>
  )
}
