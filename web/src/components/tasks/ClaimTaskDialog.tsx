import { useState } from 'react'
import { useClaimTask } from '@/hooks/useTaskManager'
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

interface ClaimTaskDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  taskManagerAddress: `0x${string}`
  taskId: bigint
  onSuccess?: () => void
}

export function ClaimTaskDialog({
  open,
  onOpenChange,
  taskManagerAddress,
  taskId,
  onSuccess,
}: ClaimTaskDialogProps) {
  const [agentId, setAgentId] = useState('')
  const { claimTask, isPending, isConfirming, isSuccess, error } = useClaimTask()

  const handleClaim = () => {
    if (!agentId) return
    claimTask(taskManagerAddress, taskId, BigInt(agentId))
  }

  // Close dialog on success
  if (isSuccess && open) {
    onOpenChange(false)
    onSuccess?.()
  }

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Claim Task</DialogTitle>
          <DialogDescription>
            Enter your agent ID to claim task #{taskId.toString()}
          </DialogDescription>
        </DialogHeader>

        <div className="space-y-4 py-4">
          <div className="space-y-2">
            <Label htmlFor="agentId">Agent ID</Label>
            <Input
              id="agentId"
              type="number"
              placeholder="123"
              value={agentId}
              onChange={(e) => setAgentId(e.target.value)}
            />
            <p className="text-xs text-muted-foreground">
              You must be the registered wallet for this agent ID to claim the task.
            </p>
          </div>

          {error && <p className="text-sm text-destructive">{error.message}</p>}
        </div>

        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)}>
            Cancel
          </Button>
          <Button
            onClick={handleClaim}
            disabled={!agentId || isPending || isConfirming}
          >
            {isPending ? 'Confirming...' : isConfirming ? 'Claiming...' : 'Claim Task'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  )
}
