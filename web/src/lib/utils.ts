import { type ClassValue, clsx } from "clsx"
import { twMerge } from "tailwind-merge"

export function cn(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs))
}

export function shortenAddress(address: string, chars = 4): string {
  return `${address.slice(0, chars + 2)}...${address.slice(-chars)}`
}

export function formatTokenAmount(amount: bigint, decimals = 18): string {
  const divisor = BigInt(10 ** decimals)
  const integerPart = amount / divisor
  const fractionalPart = amount % divisor

  if (fractionalPart === 0n) {
    return integerPart.toLocaleString()
  }

  const fractionalStr = fractionalPart.toString().padStart(decimals, '0').slice(0, 4)
  return `${integerPart.toLocaleString()}.${fractionalStr}`
}

export function parseTokenAmount(amount: string, decimals = 18): bigint {
  const [integer, fraction = ''] = amount.split('.')
  const paddedFraction = fraction.padEnd(decimals, '0').slice(0, decimals)
  return BigInt(integer + paddedFraction)
}
