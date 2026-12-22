import type { ColumnDef } from '@tanstack/react-table'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { Toaster } from 'sonner'

import { BulkBar } from './BulkBar'
import { DataTable } from './DataTable'
import { useSelection } from './use-selection'

interface Row {
  id: string
  name: string
  closed?: boolean
}

const ROWS: Row[] = [
  { id: '1', name: 'Accra' },
  { id: '2', name: 'Kumasi' },
  { id: '3', name: 'Tamale', closed: true },
]
const COLUMNS: ColumnDef<Row, unknown>[] = [
  { header: 'Name', cell: ({ row }) => row.original.name },
]

function Towns({
  rows = ROWS,
  run,
  onOpen,
}: {
  rows?: Row[]
  run: (row: Row) => Promise<void>
  onOpen?: (row: Row) => void
}) {
  const { chosen, clear, actOnEach, selection } = useSelection({
    rows,
    getId: (row: Row) => row.id,
    label: (row) => row.name,
    canSelect: (row) => !row.closed,
  })
  return (
    <>
      <Toaster />
      <BulkBar count={chosen.length} onClear={clear}>
        <button onClick={() => void actOnEach(run)}>Go</button>
      </BulkBar>
      <DataTable
        columns={COLUMNS}
        rows={rows}
        getRowId={(row) => row.id}
        caption="Towns"
        isPending={false}
        isError={false}
        onRowClick={onOpen}
        selection={selection}
      />
    </>
  )
}

const box = (name: string) => screen.getByRole('checkbox', { name })
const ALL = 'Select every row on this page'

describe('selecting rows', () => {
  it('ticks a row without opening it, and only rows that can be acted on', async () => {
    const user = userEvent.setup()
    const onOpen = vi.fn()
    render(<Towns run={vi.fn()} onOpen={onOpen} />)
    expect(screen.queryByRole('group', { name: 'With the selected rows' })).toBeNull()
    await user.click(box('Select Accra'))
    expect(onOpen).not.toHaveBeenCalled()
    expect(screen.getByRole('status')).toHaveTextContent('1 selected')
    expect(box(ALL)).toHaveAttribute('aria-checked', 'mixed')
    await user.click(box(ALL))
    expect(screen.getByRole('status')).toHaveTextContent('2 selected')
    expect(screen.queryByRole('checkbox', { name: 'Select Tamale' })).toBeNull()
    await user.click(screen.getByRole('button', { name: 'Clear' }))
    expect(box('Select Accra')).not.toBeChecked()
  })

  it('does each, keeps what failed ticked, and says why', async () => {
    const user = userEvent.setup()
    const run = vi.fn(async (row: Row) => {
      if (row.id === '2') throw new Error('Someone else has it.')
    })
    render(<Towns run={run} />)
    await user.click(box(ALL))
    await user.click(screen.getByRole('button', { name: 'Go' }))
    expect(
      await screen.findByText('1 of 2 could not be done. Kumasi: Someone else has it.'),
    ).toBeInTheDocument()
    expect(run).toHaveBeenCalledTimes(2)
    expect(box('Select Accra')).not.toBeChecked()
    expect(box('Select Kumasi')).toBeChecked()
  })

  it('never acts on a ticked row that is no longer shown', async () => {
    const user = userEvent.setup()
    const run = vi.fn(async () => {})
    const view = render(<Towns run={run} />)
    await user.click(box(ALL))
    view.rerender(<Towns run={run} rows={ROWS.slice(1)} />)
    expect(screen.getByRole('status')).toHaveTextContent('1 selected')
    await user.click(screen.getByRole('button', { name: 'Go' }))
    expect(run).toHaveBeenCalledTimes(1)
  })
})
