import type { Config } from "tailwindcss";
const config: Config = {
  content: [
    "./app/**/*.{js,ts,jsx,tsx,mdx}",
    "./components/**/*.{js,ts,jsx,tsx,mdx}",
    "./features/**/*.{js,ts,jsx,tsx,mdx}",
    "./lib/**/*.{js,ts,jsx,tsx,mdx}",
  ],
  theme: { extend: {
    colors: { page: "var(--page)", surface: "var(--surface)", text: "var(--text)", muted: "var(--muted)", border: "var(--border)", accent: "var(--accent)", success: "var(--success)", danger: "var(--danger)" },
    fontFamily: { sans: ["var(--font-inter)", "Arial", "sans-serif"], display: ["var(--font-space)", "Arial", "sans-serif"] },
    boxShadow: { glow: "0 0 36px rgb(255 75 45 / 18%)" },
  } },
  plugins: [],
};
export default config;
