import { invoke } from '@tauri-apps/api/core'

/**
 * Tiện ích ghi log xuống file trong thư mục "exception" của ứng dụng desktop.
 */
class Logger {
  private context: string

  constructor(context: string) {
    this.context = context
  }

  private async save(level: string, message: string) {
    try {
      await invoke('save_log', {
        level,
        context: this.context,
        message: String(message)
      })
    } catch (err) {
      console.error('Failed to save log to file:', err)
    }
  }

  async log(message: any) {
    console.log(`[${this.context}]`, message)
    await this.save('LOG', message)
  }

  async error(message: any) {
    console.error(`[${this.context}]`, message)
    await this.save('ERROR', message)
  }

  async warn(message: any) {
    console.warn(`[${this.context}]`, message)
    await this.save('WARN', message)
  }

  async debug(message: any) {
    console.debug(`[${this.context}]`, message)
    await this.save('DEBUG', message)
  }
}

export const createLogger = (context: string) => new Logger(context)
