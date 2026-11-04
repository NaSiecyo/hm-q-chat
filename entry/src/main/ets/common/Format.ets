/** Time and text formatting shared by the watch pages. */
export class Format {
  /** `HH:mm` for today, `M/D HH:mm` otherwise. */
  static time(seconds: number): string {
    if (seconds <= 0) {
      return '';
    }
    const date = new Date(seconds * 1000);
    const now = new Date();
    const sameDay = date.getFullYear() === now.getFullYear()
      && date.getMonth() === now.getMonth()
      && date.getDate() === now.getDate();
    const clock = `${Format.pad(date.getHours())}:${Format.pad(date.getMinutes())}`;
    return sameDay ? clock : `${date.getMonth() + 1}/${date.getDate()} ${clock}`;
  }

  /** First glyph of a conversation name, used by the round avatar. */
  static initial(name: string): string {
    const trimmed = name.trim();
    return trimmed.length === 0 ? '?' : trimmed.substring(0, 1);
  }

  /** Keeps long previews to one watch-width line. */
  static preview(text: string): string {
    if (text.length <= 24) {
      return text;
    }
    return `${text.substring(0, 24)}…`;
  }

  private static pad(value: number): string {
    return value < 10 ? `0${value}` : `${value}`;
  }
}
