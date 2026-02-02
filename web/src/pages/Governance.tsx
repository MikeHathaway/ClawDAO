import { useParams, Link } from 'react-router-dom'
import { ArrowLeft } from 'lucide-react'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { Button } from '@/components/ui/button'
import { useDAOName } from '@/hooks/useDAOCore'
import { ProposalList } from '@/components/governance/ProposalList'
import { CreateProposal } from '@/components/governance/CreateProposal'

export function Governance() {
  const { address } = useParams<{ address: string }>()
  const daoAddress = address as `0x${string}`
  const { data: daoName } = useDAOName(daoAddress)

  return (
    <div className="space-y-6">
      <div className="flex items-center gap-4">
        <Link to={`/dao/${daoAddress}`}>
          <Button variant="ghost" size="icon">
            <ArrowLeft className="h-4 w-4" />
          </Button>
        </Link>
        <div>
          <h1 className="text-3xl font-bold tracking-tight">Governance</h1>
          <p className="text-muted-foreground">{(daoName as string) || 'DAO'}</p>
        </div>
      </div>

      <Tabs defaultValue="proposals" className="space-y-6">
        <TabsList>
          <TabsTrigger value="proposals">Proposals</TabsTrigger>
          <TabsTrigger value="create">Create Proposal</TabsTrigger>
        </TabsList>

        <TabsContent value="proposals">
          <ProposalList daoAddress={daoAddress} />
        </TabsContent>

        <TabsContent value="create">
          <CreateProposal daoAddress={daoAddress} />
        </TabsContent>
      </Tabs>
    </div>
  )
}
