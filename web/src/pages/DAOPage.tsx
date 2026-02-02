import { useParams, Link } from 'react-router-dom'
import { useAccount } from 'wagmi'
import { useDAOInfo, useAgentId } from '@/hooks/useDAOCore'
import { useTokenBalance, useVotingPower } from '@/hooks/useGovernanceToken'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { Skeleton } from '@/components/ui/skeleton'
import { shortenAddress, formatTokenAmount } from '@/lib/utils'
import { Vote, ListTodo, Coins, Users, ArrowRight } from 'lucide-react'
import { DelegateForm } from '@/components/token/DelegateForm'

export function DAOPage() {
  const { address } = useParams<{ address: string }>()
  const daoAddress = address as `0x${string}`
  const { address: userAddress } = useAccount()

  const { data: daoInfo, isLoading: isLoadingInfo } = useDAOInfo(daoAddress)
  const tokenAddress = daoInfo?.[1]?.result as `0x${string}` | undefined
  const taskManagerAddress = daoInfo?.[2]?.result as `0x${string}` | undefined

  const { data: balance } = useTokenBalance(tokenAddress, userAddress)
  const { data: votingPower } = useVotingPower(tokenAddress, userAddress)
  const { data: agentId } = useAgentId(daoAddress, userAddress)

  if (isLoadingInfo) {
    return (
      <div className="space-y-6">
        <Skeleton className="h-10 w-64" />
        <div className="grid gap-4 md:grid-cols-3">
          <Skeleton className="h-32" />
          <Skeleton className="h-32" />
          <Skeleton className="h-32" />
        </div>
      </div>
    )
  }

  const daoName = daoInfo?.[0]?.result as string | undefined
  const votingDelay = daoInfo?.[5]?.result as bigint | undefined
  const votingPeriod = daoInfo?.[6]?.result as bigint | undefined

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">{daoName || 'DAO'}</h1>
          <p className="text-muted-foreground font-mono text-sm mt-1">
            {shortenAddress(daoAddress)}
          </p>
        </div>
        {agentId !== undefined && agentId !== null && (agentId as bigint) > 0n && (
          <Badge variant="outline" className="text-green-500 border-green-500/50">
            Agent #{(agentId as bigint).toString()}
          </Badge>
        )}
      </div>

      {/* Stats */}
      <div className="grid gap-4 md:grid-cols-3">
        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Your Balance</CardTitle>
            <Coins className="h-4 w-4 text-muted-foreground" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold">
              {balance !== undefined && balance !== null ? formatTokenAmount(balance as bigint) : '0'}
            </div>
            <p className="text-xs text-muted-foreground">governance tokens</p>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Voting Power</CardTitle>
            <Vote className="h-4 w-4 text-muted-foreground" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold">
              {votingPower !== undefined && votingPower !== null ? formatTokenAmount(votingPower as bigint) : '0'}
            </div>
            <p className="text-xs text-muted-foreground">
              {(votingPower as bigint | undefined) === 0n && balance !== undefined && balance !== null && (balance as bigint) > 0n
                ? 'Delegate to activate'
                : 'delegated votes'}
            </p>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Governance</CardTitle>
            <Users className="h-4 w-4 text-muted-foreground" />
          </CardHeader>
          <CardContent>
            <div className="text-sm space-y-1">
              <div className="flex justify-between">
                <span className="text-muted-foreground">Voting Delay</span>
                <span>{votingDelay?.toString() || '0'} blocks</span>
              </div>
              <div className="flex justify-between">
                <span className="text-muted-foreground">Voting Period</span>
                <span>{votingPeriod?.toString() || '0'} blocks</span>
              </div>
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Delegation */}
      {tokenAddress && (
        <Card>
          <CardHeader>
            <CardTitle>Delegate Voting Power</CardTitle>
            <CardDescription>
              Delegate your tokens to yourself or another address to activate voting power
            </CardDescription>
          </CardHeader>
          <CardContent>
            <DelegateForm tokenAddress={tokenAddress} />
          </CardContent>
        </Card>
      )}

      {/* Contract Addresses */}
      <Card>
        <CardHeader>
          <CardTitle>Contract Addresses</CardTitle>
        </CardHeader>
        <CardContent className="space-y-3">
          <div className="flex items-center justify-between">
            <span className="text-muted-foreground">DAO Core</span>
            <code className="text-sm font-mono">{shortenAddress(daoAddress)}</code>
          </div>
          {tokenAddress && (
            <div className="flex items-center justify-between">
              <span className="text-muted-foreground">Token</span>
              <code className="text-sm font-mono">{shortenAddress(tokenAddress)}</code>
            </div>
          )}
          {taskManagerAddress && (
            <div className="flex items-center justify-between">
              <span className="text-muted-foreground">Task Manager</span>
              <code className="text-sm font-mono">{shortenAddress(taskManagerAddress)}</code>
            </div>
          )}
        </CardContent>
      </Card>

      {/* Quick Links */}
      <div className="grid gap-4 md:grid-cols-2">
        <Link to={`/dao/${daoAddress}/governance`}>
          <Card className="hover:border-primary/50 transition-colors cursor-pointer h-full">
            <CardHeader>
              <div className="flex items-center justify-between">
                <div className="flex items-center gap-3">
                  <div className="p-2 rounded-lg bg-primary/10">
                    <Vote className="h-5 w-5 text-primary" />
                  </div>
                  <div>
                    <CardTitle className="text-base">Governance</CardTitle>
                    <CardDescription>Create and vote on proposals</CardDescription>
                  </div>
                </div>
                <ArrowRight className="h-4 w-4 text-muted-foreground" />
              </div>
            </CardHeader>
          </Card>
        </Link>

        <Link to={`/dao/${daoAddress}/tasks`}>
          <Card className="hover:border-primary/50 transition-colors cursor-pointer h-full">
            <CardHeader>
              <div className="flex items-center justify-between">
                <div className="flex items-center gap-3">
                  <div className="p-2 rounded-lg bg-primary/10">
                    <ListTodo className="h-5 w-5 text-primary" />
                  </div>
                  <div>
                    <CardTitle className="text-base">Tasks</CardTitle>
                    <CardDescription>Manage and execute tasks</CardDescription>
                  </div>
                </div>
                <ArrowRight className="h-4 w-4 text-muted-foreground" />
              </div>
            </CardHeader>
          </Card>
        </Link>
      </div>
    </div>
  )
}
