import { useState, useEffect } from 'react'
import { useBlockNumber } from 'wagmi'
import { Card, CardContent } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import { ProposalCard } from './ProposalCard'
import { FileText } from 'lucide-react'

interface ProposalListProps {
  daoAddress: `0x${string}`
}

interface ProposalInfo {
  id: bigint
  state: number
}

export function ProposalList({ daoAddress }: ProposalListProps) {
  const [proposals] = useState<ProposalInfo[]>([])
  const [isLoading, setIsLoading] = useState(true)

  const { data: blockNumber } = useBlockNumber({ watch: true })

  // For demonstration, we'll show a message about how proposals work
  // In production, you'd want to index ProposalCreated events

  useEffect(() => {
    // Simulate loading
    const timer = setTimeout(() => setIsLoading(false), 1000)
    return () => clearTimeout(timer)
  }, [])

  if (isLoading) {
    return (
      <div className="space-y-4">
        {[1, 2, 3].map((i) => (
          <Skeleton key={i} className="h-32 w-full" />
        ))}
      </div>
    )
  }

  if (proposals.length === 0) {
    return (
      <Card>
        <CardContent className="pt-6 text-center">
          <FileText className="h-12 w-12 mx-auto text-muted-foreground mb-4" />
          <p className="text-muted-foreground">No proposals yet</p>
          <p className="text-sm text-muted-foreground mt-1">
            Create a proposal to get started with governance
          </p>
          <p className="text-xs text-muted-foreground mt-4">
            Current block: {blockNumber?.toString() || 'Loading...'}
          </p>
        </CardContent>
      </Card>
    )
  }

  return (
    <div className="space-y-4">
      {proposals.map((proposal) => (
        <ProposalCard
          key={proposal.id.toString()}
          daoAddress={daoAddress}
          proposalId={proposal.id}
        />
      ))}
    </div>
  )
}
