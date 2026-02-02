import { useState } from 'react'
import { useTask } from '@/hooks/useTaskManager'
import { TaskStatusLabels, TaskStatusColors } from '@/lib/contracts'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Skeleton } from '@/components/ui/skeleton'
import { shortenAddress } from '@/lib/utils'
import { ClaimTaskDialog } from './ClaimTaskDialog'
import { ExecuteTaskDialog } from './ExecuteTaskDialog'

interface TaskCardProps {
  daoAddress?: `0x${string}`
  taskManagerAddress: `0x${string}`
  taskId: bigint
}

export function TaskCard({ taskManagerAddress, taskId }: TaskCardProps) {
  const [showClaimDialog, setShowClaimDialog] = useState(false)
  const [showExecuteDialog, setShowExecuteDialog] = useState(false)

  const { data: task, isLoading, refetch } = useTask(taskManagerAddress, taskId)

  if (isLoading) {
    return <Skeleton className="h-32 w-full" />
  }

  if (!task) {
    return null
  }

  const [proposer, executor, executorAgentId, dataHash, deadline, status, description] = task as [
    `0x${string}`,
    `0x${string}`,
    bigint,
    `0x${string}`,
    bigint,
    number,
    string
  ]

  const statusLabel = TaskStatusLabels[status] || 'Unknown'
  const statusColor = TaskStatusColors[status] || 'bg-gray-500/20 text-gray-500'
  const deadlineDate = new Date(Number(deadline) * 1000)
  const isExpired = deadlineDate < new Date()
  const isZeroAddress = executor === '0x0000000000000000000000000000000000000000'

  return (
    <>
      <Card>
        <CardHeader className="flex flex-row items-center justify-between pb-2">
          <div>
            <CardTitle className="text-base">Task #{taskId.toString()}</CardTitle>
            <p className="text-sm text-muted-foreground mt-1 line-clamp-1">
              {description || 'No description'}
            </p>
          </div>
          <Badge className={statusColor}>{statusLabel}</Badge>
        </CardHeader>
        <CardContent className="space-y-3">
          <div className="grid grid-cols-2 gap-4 text-sm">
            <div>
              <span className="text-muted-foreground">Proposer:</span>
              <code className="ml-2 font-mono">{shortenAddress(proposer)}</code>
            </div>
            <div>
              <span className="text-muted-foreground">Deadline:</span>
              <span className={`ml-2 ${isExpired ? 'text-destructive' : ''}`}>
                {deadlineDate.toLocaleDateString()}
              </span>
            </div>
            {!isZeroAddress && (
              <div>
                <span className="text-muted-foreground">Executor:</span>
                <code className="ml-2 font-mono">{shortenAddress(executor)}</code>
              </div>
            )}
            {executorAgentId > 0n && (
              <div>
                <span className="text-muted-foreground">Agent:</span>
                <span className="ml-2">#{executorAgentId.toString()}</span>
              </div>
            )}
          </div>

          <div className="flex gap-2">
            {status === 0 && !isExpired && (
              <Button size="sm" onClick={() => setShowClaimDialog(true)}>
                Claim Task
              </Button>
            )}
            {status === 1 && (
              <Button size="sm" onClick={() => setShowExecuteDialog(true)}>
                Execute Task
              </Button>
            )}
          </div>
        </CardContent>
      </Card>

      <ClaimTaskDialog
        open={showClaimDialog}
        onOpenChange={setShowClaimDialog}
        taskManagerAddress={taskManagerAddress}
        taskId={taskId}
        onSuccess={() => refetch()}
      />

      <ExecuteTaskDialog
        open={showExecuteDialog}
        onOpenChange={setShowExecuteDialog}
        taskManagerAddress={taskManagerAddress}
        taskId={taskId}
        dataHash={dataHash}
        onSuccess={() => refetch()}
      />
    </>
  )
}
