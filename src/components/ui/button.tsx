import type { ButtonHTMLAttributes } from "react";
import Link from "next/link";

type ButtonProps = ButtonHTMLAttributes<HTMLButtonElement> & {
  variant?: "primary" | "secondary" | "ghost";
  size?: "default" | "small";
  href?: string;
};

export function Button({ className = "", variant = "primary", size = "default", href, children, ...props }: ButtonProps) {
  if (href) return <Link className={`button button-${variant} button-${size} ${className}`} href={href}>{children}</Link>;
  return <button className={`button button-${variant} button-${size} ${className}`} {...props} />;
}
