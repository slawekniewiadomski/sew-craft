import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

import { describe, expect, it } from 'vitest';

const stylesheet = readFileSync(resolve(process.cwd(), 'src/assets/main.css'), 'utf8');

const ORANGE_700 = 'oklch(0.553 0.195 38.402)';
const BLUE_700 = 'oklch(0.488 0.243 264.376)';
const GREEN_600 = 'oklch(0.627 0.194 149.214)';

function rootToken(name: string): string | undefined {
  const rootBlock = stylesheet.match(/:root\s*\{([\s\S]*?)\}/)?.[1] ?? '';
  return rootBlock.match(new RegExp(`${name}:\\s*([^;]+);`))?.[1]?.trim();
}

describe('theme tokens', () => {
  it('uses orange-700 for the primary color', () => {
    expect(rootToken('--primary')).toBe(ORANGE_700);
  });

  it('keeps the focus ring in sync with the primary color', () => {
    expect(rootToken('--ring')).toBe(ORANGE_700);
  });

  it('keeps the primary foreground near-white', () => {
    expect(rootToken('--primary-foreground')).toBe('oklch(0.985 0 0)');
  });

  it('keeps the reference-dimension blue untouched', () => {
    expect(rootToken('--dimension-reference')).toBe(BLUE_700);
  });

  it('no longer contains the green-600 brand value', () => {
    expect(stylesheet).not.toContain(GREEN_600);
  });
});
