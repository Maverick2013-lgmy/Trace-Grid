import fs from 'fs/promises';
import path from 'path';
import { env } from '../../../config/env';
import { NotFoundError, ValidationError } from '../../../utils/errors';

export interface StorageProvider {
  save(storageKey: string, buffer: Buffer): Promise<void>;
  read(storageKey: string): Promise<Buffer>;
}

const SAFE_STORAGE_KEY_REGEX = /^[a-zA-Z0-9._-]+$/;

/**
 * Local filesystem storage provider for evidence attachments.
 * Stores opaque keys under STORAGE_LOCAL_PATH with path-traversal protection.
 */
export class LocalStorageProvider implements StorageProvider {
  private readonly baseDir: string;

  constructor(baseDir: string = env.STORAGE_LOCAL_PATH) {
    this.baseDir = path.resolve(baseDir);
  }

  private resolveSafePath(storageKey: string): string {
    if (!storageKey || !SAFE_STORAGE_KEY_REGEX.test(storageKey) || storageKey === '.' || storageKey === '..') {
      throw new ValidationError('Invalid storage key');
    }

    const targetPath = path.resolve(this.baseDir, storageKey);
    const relative = path.relative(this.baseDir, targetPath);
    if (relative.startsWith('..') || path.isAbsolute(relative)) {
      throw new ValidationError('Invalid storage key path');
    }

    return targetPath;
  }

  public async save(storageKey: string, buffer: Buffer): Promise<void> {
    const targetPath = this.resolveSafePath(storageKey);
    await fs.mkdir(this.baseDir, { recursive: true });
    await fs.writeFile(targetPath, buffer);
  }

  public async read(storageKey: string): Promise<Buffer> {
    const targetPath = this.resolveSafePath(storageKey);
    try {
      return await fs.readFile(targetPath);
    } catch (err: any) {
      if (err?.code === 'ENOENT') {
        throw new NotFoundError('Attachment binary content not found in storage');
      }
      throw err;
    }
  }
}

export const defaultStorageProvider: StorageProvider = new LocalStorageProvider();
