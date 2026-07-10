import { exec } from 'node:child_process';
import crypto from 'node:crypto';
import { promisify } from 'node:util';
import type { Request, Response } from 'express';
import { z } from 'zod';
import { db } from '@/db/index.js';
import * as model from '@/db/models.js';
import dayjs from '@/lib/dayjs.js';

const execAsync = promisify(exec);

const form = z.object({
  protocol: z.enum(['ssh', 'vmess', 'vless', 'trojan'], 'Protocol tidak valid'),
  duration: z.number('Durasi tidak valid').int().positive('Durasi minimal 1 menit'),
});

export async function trial(req: Request, res: Response) {
  const parsed = form.safeParse(req.body);
  if (!parsed.success) {
    return res.status(422).json({
      success: false,
      message: 'no!',
      errors: parsed.error.flatten().fieldErrors,
    });
  }

  const { protocol, duration } = parsed.data;
  const randomSuffix = crypto.randomBytes(3).toString('hex');
  const username = `trial-${randomSuffix}`;

  let password = '';
  if (protocol === 'ssh') {
    password = crypto.randomBytes(4).toString('hex');
  } else {
    password = crypto.randomUUID();
  }

  const expiredAt = dayjs().add(duration, 'minute').toDate();

  try {
    if (protocol === 'ssh') {
      await execAsync(`useradd -m -s /bin/false -M ${username}`);
      await execAsync(`echo "${username}:${password}" | chpasswd`);
    } else {
      const fileMap: Record<string, string> = {
        vmess: '05-quantix.json',
        vless: '06-spectrum.json',
        trojan: '07-cipheron.json',
      };

      const xrayFile = `/etc/xray/conf.d/${fileMap[protocol]}`;
      let jqCmd = '';

      if (protocol === 'trojan') {
        jqCmd = `jq '.inbounds[].settings.clients += [{"password": "${password}", "email": "${username}"}]' ${xrayFile} > ${xrayFile}.tmp && mv ${xrayFile}.tmp ${xrayFile}`;
      } else {
        jqCmd = `jq '.inbounds[].settings.clients += [{"id": "${password}", "alterId": 0, "email": "${username}"}]' ${xrayFile} > ${xrayFile}.tmp && mv ${xrayFile}.tmp ${xrayFile}`;
      }

      await execAsync(jqCmd);
      await execAsync(`systemctl restart xray`);
    }

    db.insert(model.users)
      .values({
        protocol: protocol,
        username: username,
        password: password,
        limitIp: 0,
        limitQuota: 0,
        status: 'active',
        expiredAt: expiredAt,
      })
      .run();

    return res.status(201).json({
      success: true,
      message: `ok!`,
      data: {
        username,
        password,
      },
    });
  } catch (error) {
    console.error(`[Trial API Error] Protocol: ${protocol} -`, error);
    return res.status(500).json({
      success: false,
      error: 'Terjadi kesalahan sistem saat mengeksekusi pembuatan akun',
    });
  }
}
