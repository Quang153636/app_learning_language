import { Module } from '@nestjs/common';
import { LibrarySaveService } from './library-save.service';

@Module({ providers: [LibrarySaveService], exports: [LibrarySaveService] })
export class LibrarySaveModule {}
