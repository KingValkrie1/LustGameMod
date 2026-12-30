"use client";
import { useState } from "react";
import { Share2, Check } from "lucide-react";
export function ShareButton({title}:{title:string}) {
 const [copied,setCopied]=useState(false);
 async function share(){const url=window.location.href;try { if(navigator.share) await navigator.share({title,url}); else {await navigator.clipboard.writeText(url);setCopied(true);window.setTimeout(()=>setCopied(false),1800);} } catch(error) { if(error instanceof Error&&error.name==="AbortError") return; try{await navigator.clipboard.writeText(url);setCopied(true);window.setTimeout(()=>setCopied(false),1800);}catch{setCopied(false);} }}
 return <button type="button" className="button button-secondary" onClick={share} aria-label="Share game"><>{copied?<Check size={16}/>:<Share2 size={16}/>}{copied?" Link copied":" Share"}</></button>;
}
