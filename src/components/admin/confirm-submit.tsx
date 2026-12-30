"use client";
import type { ButtonHTMLAttributes, ReactNode } from "react";
type Props=ButtonHTMLAttributes<HTMLButtonElement>&{message:string;children:ReactNode};
export function ConfirmSubmit({message,children,onClick,...props}:Props){return <button {...props} onClick={event=>{if(!window.confirm(message)){event.preventDefault();return;}onClick?.(event)}}>{children}</button>}
