import type { VideoContent } from "@/components/video-card";
import type { GameContent } from "@/components/game-card";

export const demoVideos: VideoContent[] = [
  { slug: "quiet-machines", title: "The Quiet Machines That Keep Us Moving", category: "Documentary", duration: "18:42", views: "24.8K", uploadedAt: "Dec 5, 2026", demo: true, image: "https://images.unsplash.com/photo-1519608487953-e999c86e7455?auto=format&fit=crop&w=900&q=85" },
  { slug: "after-the-last-light", title: "After the Last Light", category: "Short film", duration: "12:06", views: "18.2K", uploadedAt: "Dec 3, 2026", demo: true, image: "https://images.unsplash.com/photo-1470252649378-9c29740c9fa8?auto=format&fit=crop&w=900&q=85" },
  { slug: "making-a-world", title: "Making a World from Nothing", category: "Behind the scenes", duration: "26:15", views: "12.6K", uploadedAt: "Nov 28, 2026", demo: true, image: "https://images.unsplash.com/photo-1518709268805-4e9042af9f23?auto=format&fit=crop&w=900&q=85" },
  { slug: "city-under-glass", title: "A City Under Glass", category: "Travel", duration: "09:31", views: "9.4K", uploadedAt: "Nov 21, 2026", demo: true, image: "https://images.unsplash.com/photo-1519608487953-e999c86e7455?auto=format&fit=crop&w=900&q=85&sat=-60" },
];
export const demoGames: GameContent[] = [
  { slug: "hollow-tide", title: "Hollow Tide", genre: "Adventure", platform: "PC · Demo", image: "https://images.unsplash.com/photo-1511512578047-dfb367046420?auto=format&fit=crop&w=900&q=85", downloads: "8.4K" },
  { slug: "iron-and-ember", title: "Iron & Ember", genre: "Strategy", platform: "PC · Demo", image: "https://images.unsplash.com/photo-1518709268805-4e9042af9f23?auto=format&fit=crop&w=900&q=85", downloads: "6.1K" },
  { slug: "dustline", title: "Dustline", genre: "Action RPG", platform: "PC · Demo", image: "https://images.unsplash.com/photo-1470252649378-9c29740c9fa8?auto=format&fit=crop&w=900&q=85", downloads: "4.7K" },
];
