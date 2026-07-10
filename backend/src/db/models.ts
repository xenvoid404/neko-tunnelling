import * as t from 'drizzle-orm/sqlite-core';

export const users = t.sqliteTable(
  'users',
  {
    id: t.integer('id').primaryKey({ autoIncrement: true }),
    protocol: t.text('protocol', { enum: ['ssh', 'vmess', 'vless', 'trojan'] }).notNull(),
    username: t.text('username').notNull(),
    password: t.text('password').notNull(),
    limitIp: t.integer('limit_ip').notNull().default(0),
    usedIp: t.integer('used_ip').notNull().default(0),
    limitQuota: t.integer('limit_quota').notNull().default(0),
    usedQuota: t.integer('used_quota').notNull().default(0),
    status: t.text('status', { enum: ['active', 'expired', 'lock', 'recovery'] }).notNull(),
    expiredAt: t.integer('expired_at', { mode: 'timestamp' }).notNull(),
    createdAt: t
      .integer('created_at', { mode: 'timestamp' })
      .$defaultFn(() => new Date())
      .notNull(),
    updatedAt: t
      .integer('updated_at', { mode: 'timestamp' })
      .$defaultFn(() => new Date())
      .$onUpdateFn(() => new Date())
      .notNull(),
  },
  (table) => {
    return [t.unique('unique_username_per_protocol').on(table.protocol, table.username)];
  },
);
