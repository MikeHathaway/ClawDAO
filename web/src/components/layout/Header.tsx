import { ConnectButton } from '@rainbow-me/rainbowkit'
import { Link } from 'react-router-dom'

export function Header() {
  return (
    <header className="sticky top-0 z-50 w-full border-b bg-background/95 backdrop-blur supports-[backdrop-filter]:bg-background/60">
      <div className="container flex h-16 items-center justify-between px-4">
        <Link to="/" className="flex items-center space-x-2">
          <span className="text-xl font-bold text-primary">ClawDAO</span>
        </Link>
        <ConnectButton />
      </div>
    </header>
  )
}
