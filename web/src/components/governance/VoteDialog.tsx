import { useState } from 'react'
import { useCastVote } from '@/hooks/useDAOCore'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import { Button } from '@/components/ui/button'
import { ThumbsUp, ThumbsDown, Minus } from 'lucide-react'

interface VoteDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  daoAddress: `0x${string}`
  proposalId: bigint
}

export function VoteDialog({ open, onOpenChange, daoAddress, proposalId }: VoteDialogProps) {
  const [selectedVote, setSelectedVote] = useState<number | null>(null)
  const { castVote, isPending, isConfirming, isSuccess, error } = useCastVote()

  const handleVote = () => {
    if (selectedVote === null) return
    castVote(daoAddress, proposalId, selectedVote)
  }

  const voteOptions = [
    { value: 1, label: 'For', icon: ThumbsUp, color: 'text-green-500 border-green-500' },
    { value: 0, label: 'Against', icon: ThumbsDown, color: 'text-red-500 border-red-500' },
    { value: 2, label: 'Abstain', icon: Minus, color: 'text-gray-500 border-gray-500' },
  ]

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Cast Your Vote</DialogTitle>
          <DialogDescription>
            Vote on proposal #{proposalId.toString().slice(0, 8)}...
          </DialogDescription>
        </DialogHeader>

        <div className="grid grid-cols-3 gap-4 py-4">
          {voteOptions.map((option) => (
            <button
              key={option.value}
              onClick={() => setSelectedVote(option.value)}
              className={`flex flex-col items-center gap-2 p-4 rounded-lg border-2 transition-colors ${
                selectedVote === option.value
                  ? option.color + ' bg-secondary'
                  : 'border-border hover:border-muted-foreground'
              }`}
            >
              <option.icon className={`h-6 w-6 ${selectedVote === option.value ? option.color.split(' ')[0] : ''}`} />
              <span className="text-sm font-medium">{option.label}</span>
            </button>
          ))}
        </div>

        {error && <p className="text-sm text-destructive">{error.message}</p>}
        {isSuccess && <p className="text-sm text-green-500">Vote cast successfully!</p>}

        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)}>
            Cancel
          </Button>
          <Button
            onClick={handleVote}
            disabled={selectedVote === null || isPending || isConfirming}
          >
            {isPending ? 'Confirming...' : isConfirming ? 'Voting...' : 'Submit Vote'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  )
}
