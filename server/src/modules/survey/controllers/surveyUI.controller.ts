import { Controller, Get, Res } from '@nestjs/common';
import { Response } from 'express';
import { join } from 'path';
import { ApiTags } from '@nestjs/swagger';

@ApiTags('ui')
@Controller()
export class SurveyUIController {
  private readonly managementEntry = join(
    process.cwd(),
    '..',
    'web',
    'dist',
    'management.html',
  );

  @Get([
    '/',
    '/login',
    '/create',
    '/download',
    '/management',
    '/management/:path*',
    '/survey/:path*',
  ])
  management(@Res() res: Response) {
    res.sendFile(this.managementEntry);
  }
}
