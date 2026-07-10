import { exec } from 'node:child_process';
import crypto from 'node:crypto';
import fsp from 'node:fs/promises';
import { promisify } from 'node:util';
import { and, eq } from 'drizzle-orm';
import type { Request, Response } from 'express';
import { z } from 'zod';
import { db } from '@/db/index.js';
import * as model from '@/db/models.js';
import dayjs from '@/lib/dayjs.js';

const execAsync = promisify(exec);
const form = z.object({
  protocol: z.enum(['ssh', 'vmess', 'vless', 'trojan'], 'Protocol tidak valid'),
  username: z
    .string('Username tidak valid')
    .min(3, 'Username minimal 3 karakter')
    .max(10, 'Username maksimal 10 karakter')
    .regex(/^[a-zA-Z0-9]+$/, 'Username hanya boleh berisi huruf dan angka tanpa spasi'),
  password: z
    .string('Password tidak valid')
    .min(3, 'Password minimal 3 karakter')
    .max(10, 'Password maksimal 10 karakter')
    .regex(/^[a-zA-Z0-9]+$/, 'Password hanya boleh berisi huruf dan angka tanpa spasi')
    .optional(),
  limitIp: z.number('Limit IP tidak valid').min(0, 'Limit IP minimal 0 (unlimited)'),
  limitQuota: z.number('Limit kuota tidak valid').optional().default(0),
  expired: z.number('Tanggal expired tidak valid').min(1, 'Durasi expired minimal 1 hari'),
});

export async function create(req: Request, res: Response) {
  const parsed = form.safeParse(req.body);
  if (!parsed.success) {
    return res.status(422).json({
      success: false,
      message: 'no',
      errors: parsed.error.flatten().fieldErrors,
    });
  }

  const { protocol, username, password, limitIp, limitQuota, expired } = parsed.data;
  const expiredAt = dayjs().add(expired, 'day').toDate();
  let finalPassword = password || '';
  if (protocol === 'vmess' || protocol === 'vless' || protocol === 'trojan') {
    finalPassword = crypto.randomUUID();
  } else if (!finalPassword) {
    finalPassword = crypto.randomBytes(4).toString('hex');
  }

  try {
    const existing = db
      .select()
      .from(model.users)
      .where(and(eq(model.users.protocol, protocol), eq(model.users.username, username)))
      .get();
    if (existing) {
      return res.status(422).json({
        success: false,
        message: `no`,
        errors: { username: ['Username sudah digunakan'] },
      });
    }

    if (protocol === 'ssh') {
      const expString = dayjs(expiredAt).format('YYYY-MM-DD');
      await execAsync(`useradd -M -s /bin/false -e ${expString} ${username}`);
      await execAsync(`echo "${username}:${finalPassword}" | chpasswd`);
    } else {
      const fileMap: Record<string, string> = {
        vmess: '05-quantix.json',
        vless: '06-spectrum.json',
        trojan: '07-cipheron.json',
      };

      const xrayFile = `/etc/xray/conf.d/${fileMap[protocol]}`;
      let jqCmd = '';

      if (protocol === 'trojan') {
        jqCmd = `jq '.inbounds[].settings.clients += [{"password": "${finalPassword}", "email": "${username}"}]' ${xrayFile} > ${xrayFile}.tmp && mv ${xrayFile}.tmp ${xrayFile}`;
      } else {
        jqCmd = `jq '.inbounds[].settings.clients += [{"id": "${finalPassword}", "alterId": 0, "email": "${username}"}]' ${xrayFile} > ${xrayFile}.tmp && mv ${xrayFile}.tmp ${xrayFile}`;
      }

      await execAsync(jqCmd);
      await execAsync(`systemctl restart xray`);
    }

    db.insert(model.users)
      .values({
        protocol: protocol,
        username: username,
        password: finalPassword,
        limitIp: limitIp,
        limitQuota: limitQuota,
        status: 'active',
        expiredAt: expiredAt,
      })
      .run();

    const hostname = await fsp.readFile('/root/.mydomain', 'utf-8');
    const isp = await fsp.readFile('/root/.myisp', 'utf-8');
    const city = await fsp.readFile('/root/.mycity', 'utf-8');

    return res.status(200).json({
      success: true,
      message: 'ok',
      data: {
        hostname: hostname ?? 'Unknown',
        isp: isp ?? 'Unknown',
        city: city ?? 'Unknown',
        username,
        password: finalPassword,
        expiredAt: expiredAt,
        port: {
          tls: '443, 8443',
          none: '80, 8080',
        },
        payloadws: {
          payloadcdn: 'GET / HTTP/1.1[crlf]Host: [host_port][crlf]User-Agent: [ua][crlf]Upgrade: websocket[crlf][crlf]',
          payloadwithpath: 'GET /worryfree/ssh HTTP/1.1[crlf]Host: BUG[crlf]User-Agent: [ua][crlf]Upgrade: websocket[crlf][crlf]',
        },
      },
    });
  } catch (err) {
    console.error(`Create error protocol: ${protocol}`, err);
    return res.status(500).json({
      success: false,
      error: 'Terjadi kesalahan sistem',
    });
  }
}
