import { useState } from 'react'
import { useExecuteTask, computeTaskDataHash } from '@/hooks/useTaskManager'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Plus, Trash2, AlertTriangle } from 'lucide-react'

interface ExecuteTaskDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  taskManagerAddress: `0x${string}`
  taskId: bigint
  dataHash: `0x${string}`
  onSuccess?: () => void
}

interface ActionInput {
  target: string
  value: string
  calldata: string
}

export function ExecuteTaskDialog({
  open,
  onOpenChange,
  taskManagerAddress,
  taskId,
  dataHash,
  onSuccess,
}: ExecuteTaskDialogProps) {
  const [actions, setActions] = useState<ActionInput[]>([
    { target: '', value: '0', calldata: '0x' }
  ])
  const [hashMatch, setHashMatch] = useState<boolean | null>(null)

  const { executeTask, isPending, isConfirming, isSuccess, error } = useExecuteTask()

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

    // Verify hash when actions change
    try {
      const targets = newActions.map(a => a.target as `0x${string}`)
      const values = newActions.map(a => BigInt(a.value || '0'))
      const calldatas = newActions.map(a => (a.calldata || '0x') as `0x${string}`)
      const computedHash = computeTaskDataHash(targets, values, calldatas)
      setHashMatch(computedHash.toLowerCase() === dataHash.toLowerCase())
    } catch {
      setHashMatch(null)
    }
  }

  const handleExecute = () => {
    const targets = actions.map(a => a.target as `0x${string}`)
    const values = actions.map(a => BigInt(a.value || '0'))
    const calldatas = actions.map(a => (a.calldata || '0x') as `0x${string}`)

    executeTask(taskManagerAddress, taskId, targets, values, calldatas)
  }

  // Close dialog on success
  if (isSuccess && open) {
    onOpenChange(false)
    onSuccess?.()
  }

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-w-2xl max-h-[80vh] overflow-y-auto">
        <DialogHeader>
          <DialogTitle>Execute Task</DialogTitle>
          <DialogDescription>
            Enter the task actions to execute. The data must match the original task hash.
          </DialogDescription>
        </DialogHeader>

        <div className="space-y-4 py-4">
          <div className="text-xs font-mono bg-secondary p-2 rounded">
            Expected hash: {dataHash.slice(0, 18)}...{dataHash.slice(-16)}
          </div>

          {hashMatch === false && (
            <div className="flex items-center gap-2 text-sm text-yellow-500 bg-yellow-500/10 p-3 rounded">
              <AlertTriangle className="h-4 w-4" />
              <span>Data hash does not match. Execution will fail.</span>
            </div>
          )}

          {hashMatch === true && (
            <div className="text-sm text-green-500 bg-green-500/10 p-3 rounded">
              Data hash matches. Ready to execute.
            </div>
          )}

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
        </div>

        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)}>
            Cancel
          </Button>
          <Button
            onClick={handleExecute}
            disabled={hashMatch !== true || isPending || isConfirming}
          >
            {isPending ? 'Confirming...' : isConfirming ? 'Executing...' : 'Execute Task'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  )
}
