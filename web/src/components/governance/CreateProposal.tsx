import { useState } from 'react'
import { useAccount } from 'wagmi'
import { usePropose, useDAOInfo, encodeAuthorizeAgent, encodeExecuteMint } from '@/hooks/useDAOCore'
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Textarea } from '@/components/ui/textarea'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { parseTokenAmount } from '@/lib/utils'

interface CreateProposalProps {
  daoAddress: `0x${string}`
}

export function CreateProposal({ daoAddress }: CreateProposalProps) {
  const { address } = useAccount()
  const { propose, isPending, isConfirming, isSuccess, error } = usePropose()
  const { data: _daoInfo } = useDAOInfo(daoAddress)

  // Authorize Agent form state
  const [agentId, setAgentId] = useState('')
  const [agentWallet, setAgentWallet] = useState('')
  const [authorizeDescription, setAuthorizeDescription] = useState('')

  // Mint Tokens form state
  const [mintRecipient, setMintRecipient] = useState('')
  const [mintAmount, setMintAmount] = useState('')
  const [mintDescription, setMintDescription] = useState('')

  // Custom proposal form state
  const [customTarget, setCustomTarget] = useState('')
  const [customValue, setCustomValue] = useState('0')
  const [customCalldata, setCustomCalldata] = useState('')
  const [customDescription, setCustomDescription] = useState('')

  const handleAuthorizeAgent = (e: React.FormEvent) => {
    e.preventDefault()
    if (!address || !agentId || !agentWallet) return

    const calldata = encodeAuthorizeAgent(BigInt(agentId), agentWallet as `0x${string}`)

    propose(
      daoAddress,
      [daoAddress],
      [0n],
      [calldata],
      authorizeDescription || `Authorize agent ${agentId} with wallet ${agentWallet}`
    )
  }

  const handleMintTokens = (e: React.FormEvent) => {
    e.preventDefault()
    if (!address || !mintRecipient || !mintAmount) return

    const calldata = encodeExecuteMint(
      [mintRecipient as `0x${string}`],
      [parseTokenAmount(mintAmount)]
    )

    propose(
      daoAddress,
      [daoAddress],
      [0n],
      [calldata],
      mintDescription || `Mint ${mintAmount} tokens to ${mintRecipient}`
    )
  }

  const handleCustomProposal = (e: React.FormEvent) => {
    e.preventDefault()
    if (!address || !customTarget || !customDescription) return

    propose(
      daoAddress,
      [customTarget as `0x${string}`],
      [BigInt(customValue || '0')],
      [(customCalldata || '0x') as `0x${string}`],
      customDescription
    )
  }

  return (
    <Card>
      <CardHeader>
        <CardTitle>Create Proposal</CardTitle>
        <CardDescription>
          Submit a governance proposal for the DAO to vote on
        </CardDescription>
      </CardHeader>

      <Tabs defaultValue="authorize" className="px-6">
        <TabsList className="grid w-full grid-cols-3">
          <TabsTrigger value="authorize">Authorize Agent</TabsTrigger>
          <TabsTrigger value="mint">Mint Tokens</TabsTrigger>
          <TabsTrigger value="custom">Custom</TabsTrigger>
        </TabsList>

        <TabsContent value="authorize" className="mt-4">
          <form onSubmit={handleAuthorizeAgent}>
            <CardContent className="space-y-4 px-0">
              <div className="grid gap-4 md:grid-cols-2">
                <div className="space-y-2">
                  <Label htmlFor="agentId">Agent ID</Label>
                  <Input
                    id="agentId"
                    type="number"
                    placeholder="123"
                    value={agentId}
                    onChange={(e) => setAgentId(e.target.value)}
                    required
                  />
                </div>
                <div className="space-y-2">
                  <Label htmlFor="agentWallet">Agent Wallet</Label>
                  <Input
                    id="agentWallet"
                    placeholder="0x..."
                    value={agentWallet}
                    onChange={(e) => setAgentWallet(e.target.value)}
                    required
                  />
                </div>
              </div>
              <div className="space-y-2">
                <Label htmlFor="authorizeDescription">Description</Label>
                <Textarea
                  id="authorizeDescription"
                  placeholder="Proposal description..."
                  value={authorizeDescription}
                  onChange={(e) => setAuthorizeDescription(e.target.value)}
                />
              </div>
            </CardContent>
            <CardFooter className="px-0">
              <Button type="submit" disabled={!address || isPending || isConfirming}>
                {isPending ? 'Confirming...' : isConfirming ? 'Creating...' : 'Create Proposal'}
              </Button>
            </CardFooter>
          </form>
        </TabsContent>

        <TabsContent value="mint" className="mt-4">
          <form onSubmit={handleMintTokens}>
            <CardContent className="space-y-4 px-0">
              <div className="grid gap-4 md:grid-cols-2">
                <div className="space-y-2">
                  <Label htmlFor="mintRecipient">Recipient</Label>
                  <Input
                    id="mintRecipient"
                    placeholder="0x..."
                    value={mintRecipient}
                    onChange={(e) => setMintRecipient(e.target.value)}
                    required
                  />
                </div>
                <div className="space-y-2">
                  <Label htmlFor="mintAmount">Amount</Label>
                  <Input
                    id="mintAmount"
                    type="number"
                    placeholder="1000"
                    value={mintAmount}
                    onChange={(e) => setMintAmount(e.target.value)}
                    required
                  />
                </div>
              </div>
              <div className="space-y-2">
                <Label htmlFor="mintDescription">Description</Label>
                <Textarea
                  id="mintDescription"
                  placeholder="Proposal description..."
                  value={mintDescription}
                  onChange={(e) => setMintDescription(e.target.value)}
                />
              </div>
            </CardContent>
            <CardFooter className="px-0">
              <Button type="submit" disabled={!address || isPending || isConfirming}>
                {isPending ? 'Confirming...' : isConfirming ? 'Creating...' : 'Create Proposal'}
              </Button>
            </CardFooter>
          </form>
        </TabsContent>

        <TabsContent value="custom" className="mt-4">
          <form onSubmit={handleCustomProposal}>
            <CardContent className="space-y-4 px-0">
              <div className="grid gap-4 md:grid-cols-2">
                <div className="space-y-2">
                  <Label htmlFor="customTarget">Target Contract</Label>
                  <Input
                    id="customTarget"
                    placeholder="0x..."
                    value={customTarget}
                    onChange={(e) => setCustomTarget(e.target.value)}
                    required
                  />
                </div>
                <div className="space-y-2">
                  <Label htmlFor="customValue">ETH Value</Label>
                  <Input
                    id="customValue"
                    type="number"
                    placeholder="0"
                    value={customValue}
                    onChange={(e) => setCustomValue(e.target.value)}
                  />
                </div>
              </div>
              <div className="space-y-2">
                <Label htmlFor="customCalldata">Calldata (hex)</Label>
                <Input
                  id="customCalldata"
                  placeholder="0x..."
                  value={customCalldata}
                  onChange={(e) => setCustomCalldata(e.target.value)}
                />
              </div>
              <div className="space-y-2">
                <Label htmlFor="customDescription">Description</Label>
                <Textarea
                  id="customDescription"
                  placeholder="Proposal description..."
                  value={customDescription}
                  onChange={(e) => setCustomDescription(e.target.value)}
                  required
                />
              </div>
            </CardContent>
            <CardFooter className="px-0">
              <Button type="submit" disabled={!address || isPending || isConfirming}>
                {isPending ? 'Confirming...' : isConfirming ? 'Creating...' : 'Create Proposal'}
              </Button>
            </CardFooter>
          </form>
        </TabsContent>
      </Tabs>

      {error && (
        <CardContent>
          <p className="text-sm text-destructive">{error.message}</p>
        </CardContent>
      )}
      {isSuccess && (
        <CardContent>
          <p className="text-sm text-green-500">Proposal created successfully!</p>
        </CardContent>
      )}
    </Card>
  )
}
