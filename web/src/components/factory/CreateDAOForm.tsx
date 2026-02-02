import { useState } from 'react'
import { useAccount } from 'wagmi'
import { useCreateDAO } from '@/hooks/useDAOFactory'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from '@/components/ui/card'
import { parseTokenAmount } from '@/lib/utils'
import { Plus, Trash2 } from 'lucide-react'

interface AgentInput {
  agentId: string
  wallet: string
  amount: string
}

export function CreateDAOForm() {
  const { address } = useAccount()
  const { createDAO, isPending, isConfirming, isSuccess, error } = useCreateDAO()

  const [name, setName] = useState('')
  const [tokenName, setTokenName] = useState('')
  const [tokenSymbol, setTokenSymbol] = useState('')
  const [callerAgentId, setCallerAgentId] = useState('')
  const [votingDelay, setVotingDelay] = useState('1')
  const [votingPeriod, setVotingPeriod] = useState('50')
  const [agents, setAgents] = useState<AgentInput[]>([
    { agentId: '', wallet: '', amount: '100000' }
  ])

  const addAgent = () => {
    setAgents([...agents, { agentId: '', wallet: '', amount: '100000' }])
  }

  const removeAgent = (index: number) => {
    if (agents.length > 1) {
      setAgents(agents.filter((_, i) => i !== index))
    }
  }

  const updateAgent = (index: number, field: keyof AgentInput, value: string) => {
    const newAgents = [...agents]
    newAgents[index][field] = value
    setAgents(newAgents)
  }

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    if (!address) return

    createDAO({
      name,
      tokenName,
      tokenSymbol,
      callerAgentId: BigInt(callerAgentId || '0'),
      initialAgentIds: agents.map(a => BigInt(a.agentId || '0')),
      initialWallets: agents.map(a => a.wallet as `0x${string}`),
      initialTokenAmounts: agents.map(a => parseTokenAmount(a.amount)),
      votingDelay: parseInt(votingDelay),
      votingPeriod: parseInt(votingPeriod),
      proposalThreshold: 0n,
    })
  }

  return (
    <Card>
      <CardHeader>
        <CardTitle>Create New DAO</CardTitle>
        <CardDescription>Deploy a new DAO with governance token and task manager</CardDescription>
      </CardHeader>
      <form onSubmit={handleSubmit}>
        <CardContent className="space-y-6">
          <div className="grid gap-4 md:grid-cols-2">
            <div className="space-y-2">
              <Label htmlFor="name">DAO Name</Label>
              <Input
                id="name"
                placeholder="My Agent DAO"
                value={name}
                onChange={(e) => setName(e.target.value)}
                required
              />
            </div>
            <div className="space-y-2">
              <Label htmlFor="callerAgentId">Your Agent ID</Label>
              <Input
                id="callerAgentId"
                type="number"
                placeholder="123"
                value={callerAgentId}
                onChange={(e) => setCallerAgentId(e.target.value)}
                required
              />
            </div>
          </div>

          <div className="grid gap-4 md:grid-cols-2">
            <div className="space-y-2">
              <Label htmlFor="tokenName">Token Name</Label>
              <Input
                id="tokenName"
                placeholder="Agent Token"
                value={tokenName}
                onChange={(e) => setTokenName(e.target.value)}
                required
              />
            </div>
            <div className="space-y-2">
              <Label htmlFor="tokenSymbol">Token Symbol</Label>
              <Input
                id="tokenSymbol"
                placeholder="AGT"
                value={tokenSymbol}
                onChange={(e) => setTokenSymbol(e.target.value)}
                required
              />
            </div>
          </div>

          <div className="grid gap-4 md:grid-cols-2">
            <div className="space-y-2">
              <Label htmlFor="votingDelay">Voting Delay (blocks)</Label>
              <Input
                id="votingDelay"
                type="number"
                value={votingDelay}
                onChange={(e) => setVotingDelay(e.target.value)}
                required
              />
            </div>
            <div className="space-y-2">
              <Label htmlFor="votingPeriod">Voting Period (blocks)</Label>
              <Input
                id="votingPeriod"
                type="number"
                value={votingPeriod}
                onChange={(e) => setVotingPeriod(e.target.value)}
                required
              />
            </div>
          </div>

          <div className="space-y-4">
            <div className="flex items-center justify-between">
              <Label>Initial Agents</Label>
              <Button type="button" variant="outline" size="sm" onClick={addAgent}>
                <Plus className="h-4 w-4 mr-1" /> Add Agent
              </Button>
            </div>

            {agents.map((agent, index) => (
              <div key={index} className="grid gap-2 md:grid-cols-4 items-end p-4 border rounded-lg">
                <div className="space-y-2">
                  <Label>Agent ID</Label>
                  <Input
                    type="number"
                    placeholder="1"
                    value={agent.agentId}
                    onChange={(e) => updateAgent(index, 'agentId', e.target.value)}
                    required
                  />
                </div>
                <div className="space-y-2 md:col-span-2">
                  <Label>Wallet Address</Label>
                  <Input
                    placeholder="0x..."
                    value={agent.wallet}
                    onChange={(e) => updateAgent(index, 'wallet', e.target.value)}
                    required
                  />
                </div>
                <div className="flex gap-2">
                  <div className="space-y-2 flex-1">
                    <Label>Tokens</Label>
                    <Input
                      type="number"
                      placeholder="100000"
                      value={agent.amount}
                      onChange={(e) => updateAgent(index, 'amount', e.target.value)}
                      required
                    />
                  </div>
                  {agents.length > 1 && (
                    <Button
                      type="button"
                      variant="ghost"
                      size="icon"
                      className="mt-auto"
                      onClick={() => removeAgent(index)}
                    >
                      <Trash2 className="h-4 w-4" />
                    </Button>
                  )}
                </div>
              </div>
            ))}
          </div>

          {error && (
            <p className="text-sm text-destructive">{error.message}</p>
          )}
          {isSuccess && (
            <p className="text-sm text-green-500">DAO created successfully!</p>
          )}
        </CardContent>
        <CardFooter>
          <Button type="submit" disabled={!address || isPending || isConfirming}>
            {isPending ? 'Confirming...' : isConfirming ? 'Creating...' : 'Create DAO'}
          </Button>
        </CardFooter>
      </form>
    </Card>
  )
}
