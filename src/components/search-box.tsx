"use client";
import { useEffect, useState } from "react";
import { Search } from "lucide-react";
export function SearchBox({ initialQuery = "" }: { initialQuery?: string }) {
 const [value,setValue]=useState(initialQuery);
 useEffect(()=>{ const timer=setTimeout(()=>{ const url=new URL(window.location.href); if(value.trim()) url.searchParams.set("q",value); else url.searchParams.delete("q"); if(url.pathname==="/search"&&url.search!==window.location.search) window.history.replaceState(null,"",url); },350); return ()=>clearTimeout(timer); },[value]);
 return <form action="/search" className="search-box"><Search size={17}/><input aria-label="Search videos, games, and categories" name="q" placeholder="Search videos, games, and categories" value={value} onChange={e=>setValue(e.target.value)}/><button>Search</button></form>
}
