import { Injectable, NestMiddleware } from '@nestjs/common';
import { Request, Response, NextFunction } from 'express';
import { LoggerService } from '../../modules/logger/logger.service';
import { redactUrlForLogs } from '../utils/log-redaction.util';

@Injectable()
export class HttpLoggerMiddleware implements NestMiddleware {
  private readonly logger: LoggerService;

  constructor(loggerService: LoggerService) {
    this.logger = loggerService.createLogger('HTTP');
  }

  use(req: Request, res: Response, next: NextFunction) {
    const { method, originalUrl, ip } = req;
    const safeUrl = redactUrlForLogs(originalUrl);
    const userAgent = req.get('user-agent') || '';
    const startTime = Date.now();

    // 请求开始日志
    this.logger.http(`⬆️  ${method} ${safeUrl} - ${ip} - ${userAgent}`);

    // 响应完成时记录日志
    res.on('finish', () => {
      const { statusCode } = res;
      const responseTime = Date.now() - startTime;
      const contentLength = res.get('content-length') || '-';

      // 根据状态码选择日志级别
      if (statusCode >= 500) {
        this.logger.error({
          message: `⬇️  ${method} ${safeUrl} ${statusCode} ${responseTime}ms - ${contentLength}`,
          method,
          url: safeUrl,
          statusCode,
          responseTime,
          ip,
          userAgent,
        });
      } else if (statusCode >= 400) {
        this.logger.warn({
          message: `⬇️  ${method} ${safeUrl} ${statusCode} ${responseTime}ms - ${contentLength}`,
          method,
          url: safeUrl,
          statusCode,
          responseTime,
          ip,
          userAgent,
        });
      } else {
        this.logger.http(
          `⬇️  ${method} ${safeUrl} ${statusCode} ${responseTime}ms - ${contentLength}`,
          {
            method,
            url: safeUrl,
            statusCode,
            responseTime,
            ip,
            userAgent,
            contentLength,
          },
        );
      }
    });

    next();
  }
}
