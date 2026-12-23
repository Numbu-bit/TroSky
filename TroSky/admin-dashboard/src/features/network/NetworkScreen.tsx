import { Route, Routes } from 'react-router'

import { NotFoundPage } from '@/app/pages/StatusPages'
import { PageHeader } from '@/components/layout/PageHeader'
import { ScreenTabs } from '@/components/layout/ScreenTabs'

import { CitiesPanel } from './CitiesPanel'
import { RoutePage } from './RoutePage'
import { RouteRequestsPanel } from './RouteRequestsPanel'
import { RoutesPanel } from './RoutesPanel'
import { StopsPanel } from './StopsPanel'
import { WaitingListPanel } from './WaitingListPanel'

function NetworkTabs({ children }: { children: React.ReactNode }) {
  return (
    <>
      <PageHeader
        title="Network"
        description="The stops buses call at and the routes through them, with their timetables, the rides people want and can’t have yet, and what the public website shows."
      />
      <ScreenTabs
        label="Network"
        tabs={[
          { to: '/network', label: 'Routes', end: true },
          { to: '/network/stops', label: 'Stops' },
          { to: '/network/waiting', label: 'Waiting list' },
          { to: '/network/requests', label: 'Route requests' },
          { to: '/network/website', label: 'Website' },
        ]}
      />
      {children}
    </>
  )
}

export default function NetworkScreen() {
  return (
    <Routes>
      <Route
        index
        element={
          <NetworkTabs>
            <RoutesPanel />
          </NetworkTabs>
        }
      />
      <Route
        path="stops"
        element={
          <NetworkTabs>
            <StopsPanel />
          </NetworkTabs>
        }
      />
      <Route
        path="waiting"
        element={
          <NetworkTabs>
            <WaitingListPanel />
          </NetworkTabs>
        }
      />
      <Route
        path="requests"
        element={
          <NetworkTabs>
            <RouteRequestsPanel />
          </NetworkTabs>
        }
      />
      <Route
        path="website"
        element={
          <NetworkTabs>
            <CitiesPanel />
          </NetworkTabs>
        }
      />
      <Route path="routes/:routeId" element={<RoutePage />} />
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  )
}
