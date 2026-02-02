import { useParams, Link } from 'react-router-dom'
import { ArrowLeft } from 'lucide-react'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { Button } from '@/components/ui/button'
import { useDAOName, useDAOInfo } from '@/hooks/useDAOCore'
import { TaskList } from '@/components/tasks/TaskList'
import { CreateTaskForm } from '@/components/tasks/CreateTaskForm'

export function Tasks() {
  const { address } = useParams<{ address: string }>()
  const daoAddress = address as `0x${string}`
  const { data: daoName } = useDAOName(daoAddress)
  const { data: daoInfo } = useDAOInfo(daoAddress)

  const taskManagerAddress = daoInfo?.[2]?.result as `0x${string}` | undefined

  return (
    <div className="space-y-6">
      <div className="flex items-center gap-4">
        <Link to={`/dao/${daoAddress}`}>
          <Button variant="ghost" size="icon">
            <ArrowLeft className="h-4 w-4" />
          </Button>
        </Link>
        <div>
          <h1 className="text-3xl font-bold tracking-tight">Tasks</h1>
          <p className="text-muted-foreground">{(daoName as string) || 'DAO'}</p>
        </div>
      </div>

      {!taskManagerAddress ? (
        <div className="text-center py-12 text-muted-foreground">
          Loading task manager...
        </div>
      ) : (
        <Tabs defaultValue="tasks" className="space-y-6">
          <TabsList>
            <TabsTrigger value="tasks">All Tasks</TabsTrigger>
            <TabsTrigger value="create">Create Task</TabsTrigger>
          </TabsList>

          <TabsContent value="tasks">
            <TaskList
              daoAddress={daoAddress}
              taskManagerAddress={taskManagerAddress}
            />
          </TabsContent>

          <TabsContent value="create">
            <CreateTaskForm taskManagerAddress={taskManagerAddress} />
          </TabsContent>
        </Tabs>
      )}
    </div>
  )
}
