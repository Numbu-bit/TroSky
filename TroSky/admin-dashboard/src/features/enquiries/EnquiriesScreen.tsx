import { Route, Routes } from 'react-router'

import { NotFoundPage } from '@/app/pages/StatusPages'

import { EnquiriesList } from './EnquiriesList'
import { EnquiryPage } from './EnquiryPage'

export default function EnquiriesScreen() {
  return (
    <Routes>
      <Route index element={<EnquiriesList />} />
      <Route path=":enquiryId" element={<EnquiryPage />} />
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  )
}
