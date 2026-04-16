import * as log4js from 'log4js';
import moment from 'moment';
import { Injectable, Scope, Inject } from '@nestjs/common';
import { CONTEXT, RequestContext } from '@nestjs/microservices';

const log4jsLogger = log4js.getLogger();

@Injectable({ scope: Scope.REQUEST })
export class Logger {
  private static inited = false;

  constructor(@Inject(CONTEXT) private readonly ctx: RequestContext) {}

  static init(config: { filename: string }) {
    if (Logger.inited) {
      return;
    }

    const rawFilename = config.filename || './logs/app.log';
    // Remove .log extension if present to manually control the pattern
    const filename = rawFilename.endsWith('.log')
      ? rawFilename.slice(0, -4)
      : rawFilename;

    log4js.configure({
      appenders: {
        app: {
          type: 'dateFile',
          filename: filename,
          pattern: '-yyyy-MM-dd.log', // Generate style: app-2026-01-01.log
          alwaysIncludePattern: true,
          keepFileExt: false, // Disable auto extension handling
          mode: 0o644, // Explicitly set permissions to rw-r--r--
          numBackups: 7,
          layout: {
            type: 'pattern',
            pattern: '%m',
          },
        },
      },
      categories: {
        default: { appenders: ['app'], level: 'trace' },
      },
    });
    Logger.inited = true;
  }

  _log(message, options: { dltag?: string; level: string }) {
    const datetime = moment().format('YYYY-MM-DD HH:mm:ss.SSS');
    const level = options?.level;
    const dltag = options?.dltag ? `${options.dltag}||` : '';
    const traceIdStr = this.ctx?.['traceId']
      ? `traceid=${this.ctx?.['traceId']}||`
      : '';
    return log4jsLogger[level](
      `[${datetime}][${level.toUpperCase()}]${dltag}${traceIdStr}${message}`,
    );
  }

  info(message, options?: { dltag?: string }) {
    return this._log(message, { ...options, level: 'info' });
  }

  error(message, options?: { dltag?: string }) {
    return this._log(message, { ...options, level: 'error' });
  }

  debug(message, options?: { dltag?: string }) {
    const enabled =
      process.env.MINI_SURVEY_DEBUG || process.env.XIAOJU_SURVEY_DEBUG;
    if (
      enabled &&
      ['1', 'true', 'TRUE', 'on', 'ON'].includes(String(enabled))
    ) {
      return this._log(message, { ...options, level: 'info' });
    }
  }
}
