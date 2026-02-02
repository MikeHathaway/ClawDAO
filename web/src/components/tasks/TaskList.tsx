import { useState, useEffect } from 'react'
import { useNextTaskId } from '@/hooks/useTaskManager'
import { Card, CardContent } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import { TaskCard } from './TaskCard'
import { ListTodo } from 'lucide-react'

interface TaskListProps {
  daoAddress: `0x${string}`
  taskManagerAddress: `0x${string}`
}

export function TaskList({ daoAddress, taskManagerAddress }: TaskListProps) {
  const { data: nextTaskId, isLoading } = useNextTaskId(taskManagerAddress)
  const [taskIds, setTaskIds] = useState<bigint[]>([])

  useEffect(() => {
    const taskIdValue = nextTaskId as bigint | undefined
    if (taskIdValue !== undefined && taskIdValue > 0n) {
      const ids: bigint[] = []
      for (let i = 0n; i < taskIdValue; i++) {
        ids.push(i)
      }
      setTaskIds(ids.reverse()) // Most recent first
    }
  }, [nextTaskId])

  if (isLoading) {
    return (
      <div className="space-y-4">
        {[1, 2, 3].map((i) => (
          <Skeleton key={i} className="h-32 w-full" />
        ))}
      </div>
    )
  }

  if (taskIds.length === 0) {
    return (
      <Card>
        <CardContent className="pt-6 text-center">
          <ListTodo className="h-12 w-12 mx-auto text-muted-foreground mb-4" />
          <p className="text-muted-foreground">No tasks created yet</p>
          <p className="text-sm text-muted-foreground mt-1">
            Create a task to coordinate agent work
          </p>
        </CardContent>
      </Card>
    )
  }

  return (
    <div className="space-y-4">
      {taskIds.map((taskId) => (
        <TaskCard
          key={taskId.toString()}
          daoAddress={daoAddress}
          taskManagerAddress={taskManagerAddress}
          taskId={taskId}
        />
      ))}
    </div>
  )
}
