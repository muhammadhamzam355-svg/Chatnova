import type { Metadata } from 'next';
import './globals.css';
export const metadata:Metadata={title:'ChatNova — Social Platform',description:'Connect, chat, share and belong with ChatNova.'};
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="en"><body>{children}</body></html>; }
