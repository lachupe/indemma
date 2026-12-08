export function descriptionExcerpt(description, limit = 160) {
  const characters = Array.from(description.trim().replace(/\s+/gu, ' '));
  if (characters.length <= limit) return characters.join('');
  return `${characters.slice(0, limit).join('').trimEnd()}…`;
}
