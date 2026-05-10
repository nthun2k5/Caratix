import { Logger } from '@nestjs/common';
import * as fs from 'fs';
import * as path from 'path';

const LOG_DIR = path.join(process.cwd(), 'logs');

// Ensure log directory exists
if (!fs.existsSync(LOG_DIR)) {
  fs.mkdirSync(LOG_DIR, { recursive: true });
}

function getLogFile() {
  const now = new Date();
  const date = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
  return path.join(LOG_DIR, `${date}.log`);
}

function writeToFile(level: string, context: string, message: string) {
  const timestamp = new Date().toISOString();
  const logEntry = `[${timestamp}] [${level}] [${context}] ${message}\n`;
  fs.appendFileSync(getLogFile(), logEntry);
}

/**
 * A reusable logger utility that wraps NestJS Logger and logs to a file
 */
export class CustomLogger {
  private logger: Logger;
  private context: string;

  constructor(context: string) {
    this.logger = new Logger(context);
    this.context = context;
  }

  log(message: string) {
    this.logger.log(message);
    writeToFile('LOG', this.context, message);
  }

  error(message: string, trace?: string) {
    this.logger.error(message, trace);
    writeToFile('ERROR', this.context, `${message} ${trace || ''}`);
  }

  warn(message: string) {
    this.logger.warn(message);
    writeToFile('WARN', this.context, message);
  }

  debug(message: string) {
    this.logger.debug(message);
    writeToFile('DEBUG', this.context, message);
  }

  verbose(message: string) {
    this.logger.verbose(message);
    writeToFile('VERBOSE', this.context, message);
  }
}

// Factory function that returns a proxy to NestJS Logger to also log to file
export const createLogger = (context: string) => {
  const nestLogger = new Logger(context);
  return {
    log: (msg: string) => {
      nestLogger.log(msg);
      writeToFile('LOG', context, msg);
    },
    error: (msg: string, trace?: string) => {
      nestLogger.error(msg, trace);
      writeToFile('ERROR', context, `${msg} ${trace || ''}`);
    },
    warn: (msg: string) => {
      nestLogger.warn(msg);
      writeToFile('WARN', context, msg);
    },
    debug: (msg: string) => {
      nestLogger.debug(msg);
      writeToFile('DEBUG', context, msg);
    },
    verbose: (msg: string) => {
      nestLogger.verbose(msg);
      writeToFile('VERBOSE', context, msg);
    },
  };
};
