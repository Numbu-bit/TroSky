import { zodResolver } from '@hookform/resolvers/zod'
import { useMutation, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { useForm } from 'react-hook-form'
import { useNavigate } from 'react-router'
import { toast } from 'sonner'
import { z } from 'zod'

import { api, unwrap } from '@/api/client'
import { errorMessage } from '@/api/errors'
import type { Schemas } from '@/api/types'
import { Spinner } from '@/components/feedback/states'
import { PageHeader } from '@/components/layout/PageHeader'
import { Button } from '@/components/ui/button'
import { Card, CardContent } from '@/components/ui/card'
import { Checkbox } from '@/components/ui/checkbox'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'

/** The backend's own rule (ChangePasswordRequest). */
const schema = z
  .object({
    current: z.string().min(1, 'Enter the password you use now.'),
    next: z
      .string()
      .min(8, 'Use at least 8 characters.')
      .regex(/[A-Z]/, 'Add a capital letter.')
      .regex(/[a-z]/, 'Add a small letter.')
      .regex(/\d/, 'Add a number.'),
    again: z.string(),
  })
  .refine((values) => values.next !== values.current, {
    path: ['next'],
    message: 'Choose a password you don’t use now.',
  })
  .refine((values) => values.next === values.again, {
    path: ['again'],
    message: 'The two passwords don’t match.',
  })

type Values = z.infer<typeof schema>

const FIELDS: { name: keyof Values; label: string; autoComplete: string; hint?: string }[] = [
  { name: 'current', label: 'Current password', autoComplete: 'current-password' },
  {
    name: 'next',
    label: 'New password',
    autoComplete: 'new-password',
    hint: 'At least 8 characters, with a capital letter, a small letter and a number.',
  },
  { name: 'again', label: 'New password again', autoComplete: 'new-password' },
]

export default function ChangePasswordPage() {
  const navigate = useNavigate()
  const queryClient = useQueryClient()
  const [shown, setShown] = useState(false)
  const [failure, setFailure] = useState<string | null>(null)
  const change = useMutation({
    mutationFn: (body: Schemas['ChangePasswordRequest']) =>
      unwrap(api.POST('/api/v1/users/me/change-password', { body })),
  })
  const form = useForm<Values>({
    resolver: zodResolver(schema),
    defaultValues: { current: '', next: '', again: '' },
  })
  const { errors, isSubmitting } = form.formState

  const onSubmit = form.handleSubmit(async ({ current, next }) => {
    setFailure(null)
    try {
      await change.mutateAsync({ current_password: current, new_password: next })
    } catch (error) {
      setFailure(errorMessage(error))
      return
    }
    toast.success('Password changed. Your other devices are signed out.')
    await queryClient.invalidateQueries({ queryKey: ['me', 'sessions'] })
    await navigate('/me/sessions')
  })

  return (
    <div className="mx-auto max-w-lg">
      <PageHeader
        title="Change password"
        description="This device stays signed in. Every other device has to sign in again."
      />
      <Card>
        <CardContent>
          <form className="space-y-4" onSubmit={onSubmit} noValidate>
            {failure ? (
              <p role="alert" className="rounded-md bg-danger-soft p-3 text-sm text-danger-text">
                {failure}
              </p>
            ) : null}
            {FIELDS.map(({ name, label, autoComplete, hint }) => {
              const problem = errors[name]?.message
              const described = problem ? `${name}-error` : hint ? `${name}-hint` : undefined
              return (
                <div key={name} className="space-y-1.5">
                  <Label htmlFor={name}>{label}</Label>
                  <Input
                    id={name}
                    type={shown ? 'text' : 'password'}
                    autoComplete={autoComplete}
                    aria-invalid={problem ? true : undefined}
                    aria-describedby={described}
                    {...form.register(name)}
                  />
                  {problem ? (
                    <p id={`${name}-error`} className="text-sm text-danger-text">
                      {problem}
                    </p>
                  ) : hint ? (
                    <p id={`${name}-hint`} className="text-xs text-muted-foreground">
                      {hint}
                    </p>
                  ) : null}
                </div>
              )
            })}
            <div className="flex items-center gap-2">
              <Checkbox
                id="show-passwords"
                checked={shown}
                onCheckedChange={(value) => setShown(value === true)}
              />
              <Label htmlFor="show-passwords" className="font-normal">
                Show the passwords
              </Label>
            </div>
            <Button type="submit" disabled={isSubmitting}>
              {isSubmitting ? <Spinner label="Changing it" /> : null}
              Change password
            </Button>
          </form>
        </CardContent>
      </Card>
    </div>
  )
}
