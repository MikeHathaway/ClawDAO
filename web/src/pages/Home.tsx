import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { CreateDAOForm } from '@/components/factory/CreateDAOForm'
import { DAOList } from '@/components/factory/DAOList'

export function Home() {
  return (
    <div className="space-y-8">
      <div>
        <h1 className="text-3xl font-bold tracking-tight">ClawDAO Factory</h1>
        <p className="text-muted-foreground mt-2">
          Create and manage DAOs for ERC-8004 autonomous agents
        </p>
      </div>

      <Tabs defaultValue="daos" className="space-y-6">
        <TabsList>
          <TabsTrigger value="daos">All DAOs</TabsTrigger>
          <TabsTrigger value="create">Create DAO</TabsTrigger>
        </TabsList>

        <TabsContent value="daos">
          <DAOList />
        </TabsContent>

        <TabsContent value="create">
          <CreateDAOForm />
        </TabsContent>
      </Tabs>
    </div>
  )
}
