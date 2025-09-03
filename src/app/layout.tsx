import type { Metadata } from 'next'
import './globals.css'

export const metadata: Metadata = {
  title: 'Exhibition Map',
  description: '写真展・美術展のマップアプリケーション',
}

export default function RootLayout({
  children,
}: {
  children: React.ReactNode
}) {
  return (
    <html lang="ja">
      <body>{children}</body>
    </html>
  )
}