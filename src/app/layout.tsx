import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = { title:"CBT MTs Sindangwangi", description:"Aplikasi ujian online MTs Sindangwangi" };
export default function RootLayout({children}:{children:React.ReactNode}) {
 return <html lang="id"><body>{children}</body></html>;
}