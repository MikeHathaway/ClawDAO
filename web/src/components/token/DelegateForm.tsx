import { useState } from 'react'
import { useAccount } from 'wagmi'
import { useDelegate, useDelegates } from '@/hooks/useGovernanceToken'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { shortenAddress } from '@/lib/utils'

interface DelegateFormProps {
  tokenAddress: `0x${string}`
}

export function DelegateForm({ tokenAddress }: DelegateFormProps) {
  const { address } = useAccount()
  const [delegatee, setDelegatee] = useState('')
  const { delegate, isPending, isConfirming, isSuccess, error } = useDelegate()
  const { data: currentDelegate } = useDelegates(tokenAddress, address)

  const handleDelegateToSelf = () => {
    if (!address) return
    delegate(tokenAddress, address)
  }

  const handleDelegateToOther = (e: React.FormEvent) => {
    e.preventDefault()
    if (!delegatee) return
    delegate(tokenAddress, delegatee as `0x${string}`)
  }

  const delegateAddress = currentDelegate as `0x${string}` | undefined
  const isZeroAddress = delegateAddress === '0x0000000000000000000000000000000000000000'

  return (
    <div className="space-y-4">
      {delegateAddress && !isZeroAddress && (
        <p className="text-sm text-muted-foreground">
          Currently delegated to:{' '}
          <code className="font-mono">
            {delegateAddress === address ? 'Self' : shortenAddress(delegateAddress)}
          </code>
        </p>
      )}

      <div className="flex gap-2">
        <Button
          onClick={handleDelegateToSelf}
          disabled={!address || isPending || isConfirming}
          variant={delegateAddress === address ? 'secondary' : 'default'}
        >
          {isPending || isConfirming ? 'Delegating...' : 'Delegate to Self'}
        </Button>
      </div>

      <div className="relative">
        <div className="absolute inset-0 flex items-center">
          <span className="w-full border-t" />
        </div>
        <div className="relative flex justify-center text-xs uppercase">
          <span className="bg-card px-2 text-muted-foreground">Or delegate to another</span>
        </div>
      </div>

      <form onSubmit={handleDelegateToOther} className="flex gap-2">
        <div className="flex-1">
          <Label htmlFor="delegatee" className="sr-only">
            Delegatee Address
          </Label>
          <Input
            id="delegatee"
            placeholder="0x..."
            value={delegatee}
            onChange={(e) => setDelegatee(e.target.value)}
          />
        </div>
        <Button type="submit" disabled={!delegatee || isPending || isConfirming}>
          Delegate
        </Button>
      </form>

      {error && <p className="text-sm text-destructive">{error.message}</p>}
      {isSuccess && <p className="text-sm text-green-500">Delegation successful!</p>}
    </div>
  )
}
