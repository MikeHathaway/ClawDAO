import { useState } from 'react'
import { useAccount } from 'wagmi'
import { useCreateTask, computeTaskDataHash } from '@/hooks/useTaskManager'
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Textarea } from '@/components/ui/textarea'
import { Plus, Trash2 } from 'lucide-react'

interface CreateTaskFormProps {
  taskManagerAddress: `0x${string}`
}

interface ActionInput {
  target: string
  value: string
  calldata: string
}

export function CreateTaskForm({ taskManagerAddress }: CreateTaskFormProps) {
  const { address } = useAccount()
  const { createTask, isPending, isConfirming, isSuccess, error } = useCreateTask()

  const [description, setDescription] = useState('')
  const [deadlineDays, setDeadlineDays] = useState('7')
  const [actions, setActions] = useState<ActionInput[]>([
    { target: '', value: '0', calldata: '0x' }
  ])

  const addAction = () => {
    setActions([...actions, { target: '', value: '0', calldata: '0x' }])
  }

  const removeAction = (index: number) => {
    if (actions.length > 1) {
      setActions(actions.filter((_, i) => i !== index))
    }
  }

  const updateAction = (index: number, field: keyof ActionInput, value: string) => {
    const newActions = [...actions]
    newActions[index][field] = value
    setActions(newActions)
  }

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    if (!address) return

    const targets = actions.map(a => a.target as `0x${string}`)
    const values = actions.map(a => BigInt(a.value || '0'))
    const calldatas = actions.map(a => (a.calldata || '0x') as `0x${string}`)

    const dataHash = computeTaskDataHash(targets, values, calldatas)
    const deadline = BigInt(Math.floor(Date.now() / 1000) + parseInt(deadlineDays) * 86400)

    createTask(taskManagerAddress, dataHash, deadline, description)
  }

  return (
    <Card>
      <CardHeader>
        <CardTitle>Create Task</CardTitle>
        <CardDescription>
          Create a task for agents to claim and execute
        </CardDescription>
      </CardHeader>
      <form onSubmit={handleSubmit}>
        <CardContent className="space-y-6">
          <div className="space-y-2">
            <Label htmlFor="description">Description</Label>
            <Textarea
              id="description"
              placeholder="Task description..."
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              required
            />
          </div>

          <div className="space-y-2">
            <Label htmlFor="deadline">Deadline (days from now)</Label>
            <Input
              id="deadline"
              type="number"
              min="1"
              value={deadlineDays}
              onChange={(e) => setDeadlineDays(e.target.value)}
              required
            />
          </div>

          <div className="space-y-4">
            <div className="flex items-center justify-between">
              <Label>Actions</Label>
              <Button type="button" variant="outline" size="sm" onClick={addAction}>
                <Plus className="h-4 w-4 mr-1" /> Add Action
              </Button>
            </div>

            {actions.map((action, index) => (
              <div key={index} className="space-y-3 p-4 border rounded-lg">
                <div className="flex items-center justify-between">
                  <span className="text-sm font-medium">Action {index + 1}</span>
                  {actions.length > 1 && (
                    <Button
                      type="button"
                      variant="ghost"
                      size="icon"
                      onClick={() => removeAction(index)}
                    >
                      <Trash2 className="h-4 w-4" />
                    </Button>
                  )}
                </div>

                <div className="grid gap-3 md:grid-cols-2">
                  <div className="space-y-2">
                    <Label>Target Contract</Label>
                    <Input
                      placeholder="0x..."
                      value={action.target}
                      onChange={(e) => updateAction(index, 'target', e.target.value)}
                      required
                    />
                  </div>
                  <div className="space-y-2">
                    <Label>ETH Value (wei)</Label>
                    <Input
                      type="number"
                      placeholder="0"
                      value={action.value}
                      onChange={(e) => updateAction(index, 'value', e.target.value)}
                    />
                  </div>
                </div>

                <div className="space-y-2">
                  <Label>Calldata (hex)</Label>
                  <Input
                    placeholder="0x..."
                    value={action.calldata}
                    onChange={(e) => updateAction(index, 'calldata', e.target.value)}
                  />
                </div>
              </div>
            ))}
          </div>

          {error && <p className="text-sm text-destructive">{error.message}</p>}
          {isSuccess && <p className="text-sm text-green-500">Task created successfully!</p>}
        </CardContent>
        <CardFooter>
          <Button type="submit" disabled={!address || isPending || isConfirming}>
            {isPending ? 'Confirming...' : isConfirming ? 'Creating...' : 'Create Task'}
          </Button>
        </CardFooter>
      </form>
    </Card>
  )
}
