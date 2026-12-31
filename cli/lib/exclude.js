// Folders the user never wants scanned or cleaned (--exclude).

import fs from 'node:fs/promises';
import path from 'node:path';

/** True when `p` is `folder` or lies inside it; compares whole path components. */
export function isSameOrInside(p, folder) {
  return p === folder || p.startsWith(folder.endsWith(path.sep) ? folder : folder + path.sep);
}

/**
 * Resolve --exclude values to every spelling the scan may produce: as given,
 * with symlinks resolved, and relative to a scan root reached via a symlink.
 * A folder that does not exist is an error, so a typo cannot silently leave
 * the intended folder unprotected.
 *
 * @param {string[]} folders
 * @param {string} scanRoot absolute path of an existing directory
 * @returns {Promise<{paths: string[], coversRoot: boolean}>}
 */
export async function resolveExcluded(folders, scanRoot) {
  const realRoot = await fs.realpath(scanRoot);
  const paths = new Set();
  let coversRoot = false;
  for (const folder of folders) {
    const given = path.resolve(folder);
    const real = await fs.realpath(given);
    if (!(await fs.stat(real)).isDirectory()) {
      throw Object.assign(new Error('not a directory'), { code: 'ENOTDIR', path: given });
    }
    paths.add(given);
    paths.add(real);
    if (isSameOrInside(realRoot, real)) coversRoot = true;
    else if (isSameOrInside(real, realRoot)) paths.add(path.join(scanRoot, path.relative(realRoot, real)));
  }
  return { paths: [...paths], coversRoot };
}

/** True when removing `p` would remove excluded content. */
export function isProtected(p, excluded) {
  return excluded.some((folder) => isSameOrInside(p, folder) || isSameOrInside(folder, p));
}
