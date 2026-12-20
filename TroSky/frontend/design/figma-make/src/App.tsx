import { useState, useEffect, useRef, type ReactNode, type ReactElement } from 'react'
import troSkyLogo from '@/imports/WhatsApp_Image_2026-07-29_at_16.20.47.jpeg'
import { PhoneFrame } from './designs/Shared'
import {
  Splash,
  P1_Onboarding1, P2_Onboarding2, P3_Onboarding3,
  P4_SignUp, P5_Home, P6_SearchResults, P7_SeatSelection,
  P07_WaitingForDriver, P07_DriverAccepted, P07_MovedVehicle, P07_NotAccepted,
  P8_LiveTracking, P9_Wallet, P10_Subscribe, P11_Profile,
  P12_QRBoarding, P13_TripHistory, P14_FavouriteRoutes,
  P15_SOS, P16_RateDriver, P16_BookingDetails, P16_BookingStatusVariants,
  P16_CancelBooking, P16_CancelledConfirmation,
} from './designs/PassengerDesigns'
import {
  D1_DriverHome, D2_RideRequest, D3_ActiveRoute,
  D4_Earnings, D5_DriverProfile,
  D6_QRScanner, D7_PaymentReceipt, D8_IncidentReport, D9_Withdrawal,
} from './designs/DriverDesigns'
import AdminDesign from './designs/AdminDesigns'
import LogoDownload from './designs/LogoDownload'
import {
  V1_FleetDashboard, V2_FleetTracking, V3_VehicleDetail,
  V4_OwnerEarnings, V5_DriverManagement, V6_Maintenance, V7_OwnerProfile,
} from './designs/VehicleOwnerDesigns'

interface Screen {
  id: string
  label: string
  comp: () => ReactElement
  dark?: boolean
}

const passengerScreens: Screen[] = [
  { id: 'p0', label: 'Splash Screen', comp: Splash },
  { id: 'p1', label: 'Onboarding 1', comp: P1_Onboarding1 },
  { id: 'p2', label: 'Onboarding 2', comp: P2_Onboarding2, dark: true },
  { id: 'p3', label: 'Onboarding 3', comp: P3_Onboarding3, dark: true },
  { id: 'p4', label: 'Sign Up', comp: P4_SignUp },
  { id: 'p5', label: 'Home', comp: P5_Home },
  { id: 'p6', label: 'Search Results', comp: P6_SearchResults },
  { id: 'p7', label: 'Seat Selection', comp: P7_SeatSelection },
  { id: 'p07-waiting', label: 'P-07 Waiting for driver', comp: P07_WaitingForDriver },
  { id: 'p07-accepted', label: 'P-07 Driver accepted', comp: P07_DriverAccepted },
  { id: 'p07-moved', label: 'P-07 Moved vehicle', comp: P07_MovedVehicle },
  { id: 'p07-declined', label: 'P-07 Not accepted', comp: P07_NotAccepted },
  { id: 'p8', label: 'Live Tracking', comp: P8_LiveTracking, dark: true },
  { id: 'p9', label: 'Wallet', comp: P9_Wallet },
  { id: 'p10', label: 'Subscribe', comp: P10_Subscribe },
  { id: 'p11', label: 'Profile', comp: P11_Profile },
  { id: 'p12', label: 'QR Boarding Pass', comp: P12_QRBoarding },
  { id: 'p13', label: 'Trip History', comp: P13_TripHistory },
  { id: 'p16-booking', label: 'P-16 Booking details', comp: P16_BookingDetails },
  { id: 'p16-statuses', label: 'P-16 Status variants', comp: P16_BookingStatusVariants },
  { id: 'p16-cancel', label: 'P-16 Cancel booking sheet', comp: P16_CancelBooking },
  { id: 'p16-cancelled', label: 'P-16 Cancelled confirmation', comp: P16_CancelledConfirmation },
  { id: 'p14', label: 'Favourite Routes', comp: P14_FavouriteRoutes },
  { id: 'p15', label: 'SOS Emergency', comp: P15_SOS, dark: true },
  { id: 'p16', label: 'Rate Driver', comp: P16_RateDriver },
]

const driverScreens: Screen[] = [
  { id: 'd1', label: 'Driver Home', comp: D1_DriverHome },
  { id: 'd2', label: 'Ride Request', comp: D2_RideRequest, dark: true },
  { id: 'd3', label: 'Active Route', comp: D3_ActiveRoute, dark: true },
  { id: 'd4', label: 'Earnings', comp: D4_Earnings },
  { id: 'd5', label: 'Driver Profile', comp: D5_DriverProfile },
  { id: 'd6', label: 'Driver QR Boarding', comp: D6_QRScanner, dark: true },
  { id: 'd7', label: 'Payment Receipts', comp: D7_PaymentReceipt },
  { id: 'd8', label: 'Incident Report', comp: D8_IncidentReport },
  { id: 'd9', label: 'Withdrawal', comp: D9_Withdrawal },
]

const brandColors = [
  { hex: '#0E9E6D', name: 'Emerald Green' },
  { hex: '#1F6FB2', name: 'Sky Blue' },
  { hex: '#12263B', name: 'Deep Navy' },
  { hex: '#F4B333', name: 'Amber Gold' },
  { hex: '#E23D3D', name: 'Error Red' },
  { hex: '#F5F7FA', name: 'App Background' },
]

const vehicleOwnerScreens: Screen[] = [
  { id: 'v1', label: 'Fleet Dashboard', comp: V1_FleetDashboard },
  { id: 'v2', label: 'Live Fleet Tracking', comp: V2_FleetTracking, dark: true },
  { id: 'v3', label: 'Vehicle Detail', comp: V3_VehicleDetail },
  { id: 'v4', label: 'Fleet Earnings', comp: V4_OwnerEarnings },
  { id: 'v5', label: 'Driver Management', comp: V5_DriverManagement },
  { id: 'v6', label: 'Maintenance & Alerts', comp: V6_Maintenance },
  { id: 'v7', label: 'Owner Profile', comp: V7_OwnerProfile },
]

const allScreens = [...passengerScreens, ...driverScreens, ...vehicleOwnerScreens, { id: 'admin', label: 'Admin Dashboard', comp: () => <></>, dark: false }]

export default function App() {
  const [activeId, setActiveId] = useState('p0')
  const [phoneScale, setPhoneScale] = useState(1)
  const canvasRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    const update = () => {
      if (!canvasRef.current) return
      const { height, width } = canvasRef.current.getBoundingClientRect()
      const scaleH = (height - 48) / 694
      const scaleW = (width - 48) / 320
      setPhoneScale(Math.min(1, scaleH, scaleW))
    }
    update()
    window.addEventListener('resize', update)
    return () => window.removeEventListener('resize', update)
  }, [])

  const isAdmin = activeId === 'admin'
  const isLogoDownload = activeId === 'logo-download'
  const current = allScreens.find(s => s.id === activeId) ?? allScreens[0]
  const mobileScreens = activeId.startsWith('d') ? driverScreens : activeId.startsWith('v') ? vehicleOwnerScreens : passengerScreens
  const mobileScreen = (isAdmin ? passengerScreens[0] : (allScreens.find(s => s.id === activeId) as Screen))

  return (
    <div style={{ height: '100vh', display: 'flex', background: '#FAFAFA', fontFamily: 'var(--body)', overflow: 'hidden' }}>

      {/* ── Left sidebar ────────────────────────────────────── */}
      <aside style={{ width: 220, borderRight: '1px solid #E8EAF0', background: 'white', display: 'flex', flexDirection: 'column', flexShrink: 0 }}>
        {/* Logo */}
        <div style={{ padding: '16px 16px 14px', borderBottom: '1px solid #F0F2F5', display: 'flex', alignItems: 'center', gap: 8 }}>
          <img src={troSkyLogo} alt="TroSky" style={{ height: 26, objectFit: 'contain' }} />
          <div>
            <p style={{ fontSize: 13, fontWeight: 700, color: '#12263B', fontFamily: 'var(--heading)', lineHeight: 1 }}>TroSky</p>
            <p style={{ fontSize: 9, color: '#A0AAB4', marginTop: 2 }}>Design System</p>
          </div>
        </div>

        {/* Screen list */}
        <div style={{ flex: 1, overflowY: 'auto' }}>
          {/* Passenger App */}
          <div style={{ padding: '14px 16px 6px', fontSize: 10, fontWeight: 700, color: '#A0AAB4', letterSpacing: '0.07em' }}>PASSENGER APP</div>
          {passengerScreens.map(s => (
            <SidebarItem key={s.id} s={s} active={activeId === s.id} onClick={() => setActiveId(s.id)} />
          ))}

          {/* Driver App */}
          <div style={{ padding: '14px 16px 6px', fontSize: 10, fontWeight: 700, color: '#A0AAB4', letterSpacing: '0.07em', marginTop: 4 }}>DRIVER APP</div>
          {driverScreens.map(s => (
            <SidebarItem key={s.id} s={s} active={activeId === s.id} onClick={() => setActiveId(s.id)} />
          ))}

          {/* Vehicle Owner App */}
          <div style={{ padding: '14px 16px 6px', fontSize: 10, fontWeight: 700, color: '#A0AAB4', letterSpacing: '0.07em', marginTop: 4 }}>VEHICLE OWNER APP</div>
          {vehicleOwnerScreens.map(s => (
            <SidebarItem key={s.id} s={s} active={activeId === s.id} onClick={() => setActiveId(s.id)} />
          ))}

          {/* Admin */}
          <div style={{ padding: '14px 16px 6px', fontSize: 10, fontWeight: 700, color: '#A0AAB4', letterSpacing: '0.07em', marginTop: 4 }}>ADMIN DASHBOARD</div>
          <SidebarItem s={{ id: 'admin', label: 'Admin Interface', comp: () => <></> }} active={activeId === 'admin'} onClick={() => setActiveId('admin')} />

          {/* Assets */}
          <div style={{ padding: '14px 16px 6px', fontSize: 10, fontWeight: 700, color: '#A0AAB4', letterSpacing: '0.07em', marginTop: 4 }}>ASSETS</div>
          <SidebarItem s={{ id: 'logo-download', label: '⬇ Logo Downloads', comp: () => <></> }} active={activeId === 'logo-download'} onClick={() => setActiveId('logo-download')} />
        </div>
      </aside>

      {/* ── Center canvas ────────────────────────────────────── */}
      <main ref={canvasRef} style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', overflow: 'hidden', background: '#F0F2F8' }}>
        {isLogoDownload
          ? <div style={{ width: '100%', height: '100%', overflow: 'auto' }}><LogoDownload /></div>
          : isAdmin
          ? <div style={{ width: '100%', height: '100%', overflow: 'auto' }}><AdminDesign /></div>
          : (
            <div style={{ transform: `scale(${phoneScale})`, transformOrigin: 'center center' }}>
              <PhoneFrame label={mobileScreen.label}>
                <mobileScreen.comp />
              </PhoneFrame>
            </div>
          )
        }
      </main>

      {/* ── Right specs panel ───────────────────────────────── */}
      {!isAdmin && !isLogoDownload && (
        <aside style={{ width: 210, borderLeft: '1px solid #E8EAF0', background: 'white', overflowY: 'auto', flexShrink: 0, padding: '20px 16px' }}>
          <p style={{ fontSize: 10, fontWeight: 700, color: '#A0AAB4', letterSpacing: '0.08em', marginBottom: 12 }}>SCREEN INFO</p>
          <p style={{ fontSize: 10, color: '#A0AAB4', marginBottom: 3 }}>CURRENT</p>
          <p style={{ fontSize: 14, fontWeight: 700, color: '#12263B', marginBottom: 16, fontFamily: 'var(--heading)' }}>{current.label}</p>

          <Divider />

          <Section label="DESIGN SPECS">
            {[['Frame', '390 × 844'], ['Scale', '1× / @3x'], ['Platform', 'iOS 17+'], ['Theme', current.dark ? 'Dark' : 'Light']].map(([k, v]) => (
              <Row key={k} label={k} value={v} />
            ))}
          </Section>

          <Divider />

          <Section label="BRAND COLORS">
            {brandColors.map(c => (
              <div key={c.hex} style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 7 }}>
                <div style={{ width: 22, height: 22, borderRadius: 6, background: c.hex, flexShrink: 0, border: c.hex === '#F5F7FA' ? '1px solid #E0E4EA' : 'none' }} />
                <div>
                  <p style={{ fontSize: 11, fontWeight: 600, color: '#3D4552', lineHeight: 1.2 }}>{c.name}</p>
                  <p style={{ fontSize: 9, color: '#A0AAB4', fontFamily: 'monospace' }}>{c.hex}</p>
                </div>
              </div>
            ))}
          </Section>

          <Divider />

          <Section label="FONTS">
            {[['Plus Jakarta Sans', 'Headings · ExtraBold'], ['Inter', 'Body · Regular']].map(([name, role]) => (
              <div key={name} style={{ marginBottom: 10 }}>
                <p style={{ fontSize: 12, fontWeight: 700, color: '#12263B', fontFamily: name.includes('Jakarta') ? 'var(--heading)' : 'var(--body)' }}>{name}</p>
                <p style={{ fontSize: 10, color: '#A0AAB4' }}>{role}</p>
              </div>
            ))}
          </Section>

          <Divider />

          <Section label="SCREEN COUNT">
            <div style={{ display: 'flex', gap: 8 }}>
              <div style={{ flex: 1, background: 'rgba(14,158,109,0.08)', borderRadius: 8, padding: '8px 6px', textAlign: 'center' }}>
                <p style={{ fontSize: 18, fontWeight: 800, color: '#0E9E6D', fontFamily: 'var(--heading)' }}>
                  {mobileScreens.findIndex(s => s.id === activeId) + 1}
                </p>
                <p style={{ fontSize: 9, color: '#A0AAB4' }}>CURRENT</p>
              </div>
              <div style={{ flex: 1, background: '#F5F7FA', borderRadius: 8, padding: '8px 6px', textAlign: 'center' }}>
                <p style={{ fontSize: 18, fontWeight: 800, color: '#12263B', fontFamily: 'var(--heading)' }}>{mobileScreens.length}</p>
                <p style={{ fontSize: 9, color: '#A0AAB4' }}>TOTAL</p>
              </div>
            </div>
          </Section>
        </aside>
      )}
    </div>
  )
}

function SidebarItem({ s, active, onClick }: { s: Screen; active: boolean; onClick: () => void }) {
  return (
    <button
      onClick={onClick}
      style={{
        display: 'block', width: '100%', textAlign: 'left', padding: '8px 16px', fontSize: 13,
        fontWeight: active ? 600 : 400, cursor: 'pointer', border: 'none', transition: 'all 0.12s',
        background: active ? 'rgba(14,158,109,0.08)' : 'transparent',
        color: active ? '#0B7E57' : '#3D4552',
        borderLeft: active ? '3px solid #0E9E6D' : '3px solid transparent',
      }}
    >
      {s.label}
    </button>
  )
}

function Divider() {
  return <div style={{ height: 1, background: '#F0F2F5', marginBottom: 16 }} />
}

function Section({ label, children }: { label: string; children: ReactNode }) {
  return (
    <div style={{ marginBottom: 16 }}>
      <p style={{ fontSize: 10, fontWeight: 700, color: '#A0AAB4', letterSpacing: '0.08em', marginBottom: 10 }}>{label}</p>
      {children}
    </div>
  )
}

function Row({ label, value }: { label: string; value: string }) {
  return (
    <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 7 }}>
      <span style={{ fontSize: 11, color: '#A0AAB4' }}>{label}</span>
      <span style={{ fontSize: 11, fontWeight: 600, color: '#3D4552' }}>{value}</span>
    </div>
  )
}
