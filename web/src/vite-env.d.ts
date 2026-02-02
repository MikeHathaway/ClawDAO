/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_WALLET_CONNECT_PROJECT_ID: string
  readonly VITE_FACTORY_ADDRESS: string
  readonly VITE_IDENTITY_REGISTRY: string
  readonly VITE_REPUTATION_REGISTRY: string
}

interface ImportMeta {
  readonly env: ImportMetaEnv
}
