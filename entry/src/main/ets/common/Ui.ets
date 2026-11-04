/**
 * Small visual helpers shared by the watch pages: per-conversation avatar colors
 * and text used by the round avatars, so lists read as distinct rows at a glance.
 */
export class Ui {
  private static readonly AVATAR_COLORS: string[] = [
    '#2F6FED',
    '#7C5CFC',
    '#0EA5A4',
    '#E0654F',
    '#C2459B',
    '#3A8F5B'
  ];

  /** Stable solid color for one conversation or member name. */
  static avatarColor(name: string): string {
    let hash = 0;
    for (let index = 0; index < name.length; index++) {
      hash = (hash * 31 + name.charCodeAt(index)) % 9973;
    }
    return Ui.AVATAR_COLORS[hash % Ui.AVATAR_COLORS.length];
  }

  /** Initial drawn inside the avatar. */
  static initial(name: string): string {
    const trimmed = name.trim();
    return trimmed.length === 0 ? '?' : trimmed.substring(0, 1);
  }

  /** Compact relative label used on dividers and rows. */
  static shortTime(seconds: number): string {
    if (seconds <= 0) {
      return '';
    }
    const date = new Date(seconds * 1000);
    const hours = date.getHours();
    const minutes = date.getMinutes();
    const clock = `${hours < 10 ? `0${hours}` : `${hours}`}:${minutes < 10 ? `0${minutes}` : `${minutes}`}`;
    const now = new Date();
    if (date.getFullYear() === now.getFullYear() && date.getMonth() === now.getMonth() && date.getDate() === now.getDate()) {
      return clock;
    }
    return `${date.getMonth() + 1}/${date.getDate()} ${clock}`;
  }
}
