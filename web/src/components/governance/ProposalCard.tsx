import { useReadContract, useReadContracts } from 'wagmi'
import { DAOCoreABI, ProposalStateLabels, ProposalStateColors } from '@/lib/contracts'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Skeleton } from '@/components/ui/skeleton'
import { formatTokenAmount } from '@/lib/utils'
import { VoteDialog } from './VoteDialog'
import { useState } from 'react'

interface ProposalCardProps {
  daoAddress: `0x${string}`
  proposalId: bigint
}

export function ProposalCard({ daoAddress, proposalId }: ProposalCardProps) {
  const [showVoteDialog, setShowVoteDialog] = useState(false)

  const { data: state, isLoading: isLoadingState } = useReadContract({
    address: daoAddress,
    abi: DAOCoreABI,
    functionName: 'state',
    args: [proposalId],
  })

  const { data: votes } = useReadContracts({
    contracts: [
      {
        address: daoAddress,
        abi: DAOCoreABI,
        functionName: 'proposalVotes',
        args: [proposalId],
      },
    ],
  })

  if (isLoadingState) {
    return <Skeleton className="h-32 w-full" />
  }

  const proposalState = state as number
  const stateLabel = ProposalStateLabels[proposalState] || 'Unknown'
  const stateColor = ProposalStateColors[proposalState] || 'bg-gray-500/20 text-gray-500'

  // Parse votes if available
  const voteData = votes?.[0]?.result as [bigint, bigint, bigint] | undefined
  const againstVotes = voteData?.[0] || 0n
  const forVotes = voteData?.[1] || 0n
  const abstainVotes = voteData?.[2] || 0n
  const totalVotes = againstVotes + forVotes + abstainVotes

  return (
    <>
      <Card>
        <CardHeader className="flex flex-row items-center justify-between">
          <div>
            <CardTitle className="text-base font-mono">
              Proposal #{proposalId.toString().slice(0, 8)}...
            </CardTitle>
            <Badge className={stateColor}>{stateLabel}</Badge>
          </div>
          {proposalState === 1 && (
            <Button size="sm" onClick={() => setShowVoteDialog(true)}>
              Vote
            </Button>
          )}
        </CardHeader>
        <CardContent>
          <div className="grid grid-cols-3 gap-4 text-center">
            <div>
              <p className="text-sm text-muted-foreground">For</p>
              <p className="text-lg font-semibold text-green-500">
                {formatTokenAmount(forVotes)}
              </p>
            </div>
            <div>
              <p className="text-sm text-muted-foreground">Against</p>
              <p className="text-lg font-semibold text-red-500">
                {formatTokenAmount(againstVotes)}
              </p>
            </div>
            <div>
              <p className="text-sm text-muted-foreground">Abstain</p>
              <p className="text-lg font-semibold text-gray-500">
                {formatTokenAmount(abstainVotes)}
              </p>
            </div>
          </div>
          {totalVotes > 0n && (
            <div className="mt-4 h-2 rounded-full bg-secondary overflow-hidden flex">
              <div
                className="bg-green-500 h-full"
                style={{ width: `${Number((forVotes * 100n) / totalVotes)}%` }}
              />
              <div
                className="bg-red-500 h-full"
                style={{ width: `${Number((againstVotes * 100n) / totalVotes)}%` }}
              />
              <div
                className="bg-gray-500 h-full"
                style={{ width: `${Number((abstainVotes * 100n) / totalVotes)}%` }}
              />
            </div>
          )}
        </CardContent>
      </Card>

      <VoteDialog
        open={showVoteDialog}
        onOpenChange={setShowVoteDialog}
        daoAddress={daoAddress}
        proposalId={proposalId}
      />
    </>
  )
}
