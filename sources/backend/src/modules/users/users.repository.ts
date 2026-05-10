import { Injectable } from '@nestjs/common';
import { db } from '../../database/connect.database';

export type UserRecord = {
  id: string;
  email: string;
  password: string;
  createdAt: Date;
  updatedAt: Date;
};

export type CreateUserRecord = {
  email: string;
  password: string;
};

export type UpdateUserRecord = Partial<
  Omit<CreateUserRecord, 'id' | 'createdAt'>
> & { updatedAt?: Date };

const selectUserSql = `
  SELECT
    id,
    email,
    password,
    created_at AS "createdAt",
    updated_at AS "updatedAt"
  FROM users.users
`;

@Injectable()
export class UsersRepository {
  async findAll() {
    const result = await db.query<UserRecord>(`${selectUserSql} ORDER BY created_at DESC`);
    return result.rows;
  }

  async findById(id: string) {
    const result = await db.query<UserRecord>(`${selectUserSql} WHERE id = $1 LIMIT 1`, [id]);
    return result.rows[0];
  }

  async findByEmail(email: string) {
    const result = await db.query<UserRecord>(`${selectUserSql} WHERE email = $1 LIMIT 1`, [email]);
    return result.rows[0];
  }

  async create(data: CreateUserRecord) {
    const result = await db.query<UserRecord>(
      `
        INSERT INTO users.users (email, password)
        VALUES ($1, $2)
        RETURNING id, email, password, created_at AS "createdAt", updated_at AS "updatedAt"
      `,
      [data.email, data.password],
    );

    return result.rows[0];
  }

  async update(id: string, data: UpdateUserRecord) {
    const fields: string[] = [];
    const values: unknown[] = [];

    if (data.email !== undefined) {
      values.push(data.email);
      fields.push(`email = $${values.length}`);
    }

    if (data.password !== undefined) {
      values.push(data.password);
      fields.push(`password = $${values.length}`);
    }

    values.push(data.updatedAt || new Date());
    fields.push(`updated_at = $${values.length}`);
    values.push(id);

    const result = await db.query<UserRecord>(
      `
        UPDATE users.users
        SET ${fields.join(', ')}
        WHERE id = $${values.length}
        RETURNING id, email, password, created_at AS "createdAt", updated_at AS "updatedAt"
      `,
      values,
    );

    return result.rows[0];
  }

  async delete(id: string) {
    const result = await db.query<UserRecord>(
      `
        DELETE FROM users.users
        WHERE id = $1
        RETURNING id, email, password, created_at AS "createdAt", updated_at AS "updatedAt"
      `,
      [id],
    );

    return result.rows[0];
  }
}
