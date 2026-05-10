import { createHash } from 'crypto';
import { existsSync, readdirSync, readFileSync, statSync } from 'fs';
import { basename, resolve, relative, join } from 'path';
import { Client } from 'pg';
import { createLogger } from '../common/logger.common';
import databaseConfig from '../configs/database.config';

type DatabaseConfig = ReturnType<typeof databaseConfig>;

type SchemaFile = {
  name: string; // Tên hiển thị kèm thư mục để định danh duy nhất (vd: system/000_init.sql)
  path: string;
  sql: string;
  checksum: string;
};

const logger = createLogger('DatabaseInit');

const MIGRATION_TABLE_SQL = `
CREATE SCHEMA IF NOT EXISTS common;

CREATE TABLE IF NOT EXISTS common.schema_migrations (
  file_name varchar(255) PRIMARY KEY,
  checksum varchar(64),
  executed_at timestamp DEFAULT now() NOT NULL
);
`;

function quoteIdentifier(value: string) {
  return `"${value.replace(/"/g, '""')}"`;
}

function checksum(content: string) {
  return createHash('sha256').update(content).digest('hex');
}

function getBackendRoot() {
  const candidates = [
    process.cwd(),
    resolve(process.cwd(), 'sources/backend'),
    resolve(__dirname, '../../..'),
    resolve(__dirname, '../..'),
  ];

  return (
    candidates.find(
      (path) =>
        existsSync(resolve(path, 'package.json')) &&
        existsSync(resolve(path, 'src/database/schema')),
    ) || process.cwd()
  );
}

/**
 * Hàm quét đệ quy tất cả các file SQL
 */
function getAllSqlFiles(dir: string, baseDir: string): SchemaFile[] {
  let results: SchemaFile[] = [];
  if (!existsSync(dir)) return results;

  const list = readdirSync(dir);
  list.forEach((file) => {
    const filePath = join(dir, file);
    const stat = statSync(filePath);

    if (stat && stat.isDirectory()) {
      results = results.concat(getAllSqlFiles(filePath, baseDir));
    } else if (file.endsWith('.sql')) {
      const sql = readFileSync(filePath, 'utf8');
      results.push({
        name: relative(baseDir, filePath).replace(/\\/g, '/'), // Dùng đường dẫn tương đối làm ID
        path: filePath,
        sql,
        checksum: checksum(sql),
      });
    }
  });

  return results;
}

function getSchemaFiles(): SchemaFile[] {
  const schemaDir = resolve(getBackendRoot(), 'src/database/schema');

  if (!existsSync(schemaDir)) {
    logger.warn(`Schema directory not found: ${schemaDir}`);
    return [];
  }

  const files = getAllSqlFiles(schemaDir, schemaDir);

  // Sắp xếp thông minh theo số thứ tự trong tên file
  return files.sort((a, b) => {
    const fileA = basename(a.path);
    const fileB = basename(b.path);
    return fileA.localeCompare(fileB, undefined, { numeric: true, sensitivity: 'base' });
  });
}

async function ensureDatabaseExists(config: DatabaseConfig) {
  const client = new Client({ ...config, database: 'postgres' });

  try {
    await client.connect();
    const result = await client.query(
      'SELECT 1 FROM pg_database WHERE datname = $1',
      [config.database],
    );

    if (result.rowCount) return;

    logger.log(`Creating database ${config.database}...`);
    await client.query(`CREATE DATABASE ${quoteIdentifier(config.database)}`);
    logger.log(`Database ${config.database} created successfully.`);
  } finally {
    await client.end().catch(() => {});
  }
}

async function getCurrentChecksum(client: Client, fileName: string) {
  try {
    const result = await client.query<{ checksum: string | null }>(
      'SELECT checksum FROM common.schema_migrations WHERE file_name = $1',
      [fileName],
    );
    return result.rows[0]?.checksum;
  } catch (e) {
    return null;
  }
}

async function runSchemaFile(client: Client, file: SchemaFile) {
  const currentChecksum = await getCurrentChecksum(client, file.name);

  if (currentChecksum === file.checksum) {
    return; // Đã chạy và không có thay đổi
  }

  logger.log(`Executing schema file: ${file.name}`);
  await client.query('BEGIN');

  try {
    await client.query(file.sql);
    await client.query(
      `
      INSERT INTO common.schema_migrations (file_name, checksum, executed_at)
      VALUES ($1, $2, now())
      ON CONFLICT (file_name)
      DO UPDATE SET checksum = EXCLUDED.checksum, executed_at = now()
      `,
      [file.name, file.checksum],
    );
    await client.query('COMMIT');
    logger.log(`✅ Success: ${file.name}`);
  } catch (error) {
    await client.query('ROLLBACK');
    logger.error(`❌ Failed: ${file.name} - ${error.message}`);
    // Nếu là file quan trọng (000_) thì dừng hẳn hệ thống
    if (file.name.includes('000')) throw error;
  }
}

async function runSchemaFiles(config: DatabaseConfig) {
  const client = new Client(config);
  const schemaFiles = getSchemaFiles();

  try {
    await client.connect();
    // Khởi tạo bảng migration trước
    await client.query(MIGRATION_TABLE_SQL);

    for (const file of schemaFiles) {
      await runSchemaFile(client, file);
    }
  } finally {
    await client.end().catch(() => {});
  }
}

export async function initializeDatabase() {
  const config = databaseConfig();

  try {
    await ensureDatabaseExists(config);
    await runSchemaFiles(config);
  } catch (error) {
    logger.error('Failed to initialize database:', error.message);
    throw error;
  }
}
