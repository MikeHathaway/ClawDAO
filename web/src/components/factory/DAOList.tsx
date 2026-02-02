import { Link } from 'react-router-dom'
import { useAllDAOs } from '@/hooks/useDAOFactory'
import { useDAOName } from '@/hooks/useDAOCore'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import { shortenAddress } from '@/lib/utils'
import { ArrowRight, Building2 } from 'lucide-react'

function DAOCard({ address }: { address: `0x${string}` }) {
  const { data: name, isLoading } = useDAOName(address)

  return (
    <Link to={`/dao/${address}`}>
      <Card className="hover:border-primary/50 transition-colors cursor-pointer">
        <CardHeader className="flex flex-row items-center justify-between pb-2">
          <div className="flex items-center gap-3">
            <div className="p-2 rounded-lg bg-primary/10">
              <Building2 className="h-5 w-5 text-primary" />
            </div>
            <div>
              <CardTitle className="text-base">
                {isLoading ? <Skeleton className="h-5 w-32" /> : (name as string) || 'Unknown DAO'}
              </CardTitle>
              <p className="text-xs text-muted-foreground font-mono">{shortenAddress(address)}</p>
            </div>
          </div>
          <ArrowRight className="h-4 w-4 text-muted-foreground" />
        </CardHeader>
      </Card>
    </Link>
  )
}

export function DAOList() {
  const { data: daos, isLoading, error } = useAllDAOs()

  if (isLoading) {
    return (
      <div className="space-y-3">
        {[1, 2, 3].map((i) => (
          <Skeleton key={i} className="h-20 w-full" />
        ))}
      </div>
    )
  }

  if (error) {
    return (
      <Card className="border-destructive/50">
        <CardContent className="pt-6">
          <p className="text-destructive text-sm">Failed to load DAOs: {error.message}</p>
        </CardContent>
      </Card>
    )
  }

  const daoList = daos as `0x${string}`[] | undefined
  if (!daoList || daoList.length === 0) {
    return (
      <Card>
        <CardContent className="pt-6 text-center">
          <Building2 className="h-12 w-12 mx-auto text-muted-foreground mb-4" />
          <p className="text-muted-foreground">No DAOs created yet</p>
          <p className="text-sm text-muted-foreground mt-1">Create your first DAO to get started</p>
        </CardContent>
      </Card>
    )
  }

  return (
    <div className="space-y-3">
      {daoList.map((address) => (
        <DAOCard key={address} address={address} />
      ))}
    </div>
  )
}
