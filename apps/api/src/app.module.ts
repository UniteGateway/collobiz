import { Module } from '@nestjs/common';
import { APP_FILTER, APP_GUARD, APP_INTERCEPTOR } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { DbModule } from './db/client';
import { AuditModule } from './common/audit.service';
import { AdaptersModule } from './common/adapters';
import { AuthGuard } from './common/auth.guard';
import { AllExceptionsFilter } from './common/http';
import { IdempotencyInterceptor } from './common/idempotency';
import { SystemModule } from './modules/system/system.controller';
import { PublicEnquiryController } from './modules/support/public-enquiry.controller';
import { IdentityModule } from './modules/identity/identity.module';
import { OnboardingModule } from './modules/onboarding/onboarding.module';
import { CatalogModule } from './modules/catalog/catalog.controller';
import { OpportunitiesModule } from './modules/opportunities/opportunities.controller';
import { LeadsModule } from './modules/leads/leads.controller';
import { CrmModule } from './modules/crm/crm.controller';
import { CommissionsModule } from './modules/commissions/commissions.controller';
import { CommsModule } from './modules/comms/comms.controller';
import { GlobalModule } from './modules/global/global.controller';
import { GrowthModule } from './modules/growth/growth.controller';
import { HomeModule } from './modules/home/home.controller';
import { TradingModule } from './modules/trading/trading.controller';
import { ProjectsModule } from './modules/projects/projects.controller';
import { ContractsModule } from './modules/contracts/contracts.controller';
import { TendersModule } from './modules/tenders/tenders.controller';
import { TeamsModule } from './modules/teams/teams.controller';
import { OffersModule } from './modules/offers/offers.controller';
import { VenturesModule } from './modules/ventures/ventures.controller';
import { SolbidModule } from './modules/solbid/solbid.controller';
import { PilotModule } from './modules/pilot/pilot.controller';
import { GrowthDeskModule } from './modules/growth-desk/growth-desk.controller';
import { WorkspaceModule } from './modules/workspace/workspace.controller';
import { ErpModule } from './modules/erp/erp.controller';
import { FranchiseModule } from './modules/franchise/franchise.controller';
import { UniteNetworkModule } from './modules/unite-network/network.module';
import { ProductSalesModule } from './modules/product-sales/product-sales.controller';
import { ModuleDocumentsModule } from './modules/module-documents/module-documents.controller';
import { DashboardContentModule } from './modules/home/dashboard-content.controller';
import { CommunityModule } from './modules/community/community.controller';
import { ActionOsModule } from './modules/action-os/action-os.controller';
import { EnergyModule } from './modules/energy/energy.controller';
import { CollabOpsModule } from './modules/collab-ops/collab-ops.module';
import { TrustFinanceModule } from './modules/trust-finance/trust-finance.module';
import { Eb5Module } from './modules/eb5/eb5.module';
import { LiveModule } from './modules/community/live';
import { PropertyModule } from './modules/property/property.controller';
import { config } from './config';

import { SolarModule } from './modules/solar/solar.controller';
import { PromotionsModule } from './modules/promotions/promotions.controller';
import { V2Module } from './modules/v2/delivery.controller';
import { XchangeModule } from './modules/xchange/xchange.controller';
import { CollabModule } from './modules/collab/collab.controller';
import { BoardRoomsModule } from './modules/board-rooms/board-rooms.controller';
import { JoinModule } from './modules/join/join.controller';
import { BizoModule } from './modules/bizo/bizo.controller';
import { BrandChannelsModule } from './modules/brand-channels/brand-channels.controller';
import { SiteModule } from './modules/site/site.controller';
import { UniteClubModule } from './modules/unite-club/unite-club.controller';
import { PowertradeModule } from './modules/powertrade/powertrade.controller';
import { VentureAiModule } from './modules/venture-ai/venture-ai.controller';
import { ComearnModule } from './modules/comearn/comearn.module';
import { CollabFinderModule } from './modules/collab-finder/finder.controller';
import { TrustModule } from './modules/trust/trust.controller';
import { WhatsappModule } from './modules/whatsapp/whatsapp.controller';
import { WebFeedModule } from './modules/web-feed/web-feed.controller';
import { HtLeadsModule } from './modules/ht-leads/ht-leads.controller';
import { ProductFactoryModule } from './modules/product-factory/product-factory.controller';
import { PowerroiModule } from './modules/powerroi/powerroi.controller';
import { ImportsModule } from './modules/imports/imports.controller';
import { GstModule } from './modules/gst/gst.controller';
import { ChannelsModule } from './modules/channels/channels.controller';
import { BillingModule } from './modules/billing/billing.controller';
export const FEATURE_MODULES = [SystemModule, IdentityModule, OnboardingModule, CatalogModule, OpportunitiesModule, LeadsModule, CrmModule, TeamsModule, TendersModule, ContractsModule, ProjectsModule, TradingModule, CommissionsModule, CommsModule, HomeModule, GrowthModule, GlobalModule, OffersModule, VenturesModule, PilotModule, GrowthDeskModule, WorkspaceModule, ErpModule, FranchiseModule, UniteNetworkModule, ProductSalesModule, ModuleDocumentsModule, DashboardContentModule, CommunityModule, LiveModule, ActionOsModule, EnergyModule, CollabOpsModule, TrustFinanceModule, Eb5Module, PropertyModule, SolarModule, SolbidModule, PromotionsModule, V2Module, XchangeModule, ImportsModule, GstModule, ChannelsModule, BillingModule, CollabModule, JoinModule, BizoModule, BrandChannelsModule, SiteModule, UniteClubModule, PowertradeModule, VentureAiModule, ComearnModule, CollabFinderModule, TrustModule, WhatsappModule, WebFeedModule, PowerroiModule, HtLeadsModule, ProductFactoryModule, BoardRoomsModule];

@Module({
  imports: [
    DbModule,
    AuditModule,
    AdaptersModule,
    ThrottlerModule.forRoot({
      throttlers: [{ ttl: 60_000, limit: config().API_RATE_LIMIT }],
      // Tests opt in to rate limiting per request so suites can log in many personas quickly.
      skipIf: (ec) => config().NODE_ENV === 'test' && !ec.switchToHttp().getRequest().headers['x-enforce-throttle'],
    }),
    ...FEATURE_MODULES,
  ],
  controllers: [PublicEnquiryController],
  providers: [
    { provide: APP_GUARD, useClass: ThrottlerGuard },
    { provide: APP_GUARD, useClass: AuthGuard },
    { provide: APP_INTERCEPTOR, useClass: IdempotencyInterceptor },
    { provide: APP_FILTER, useClass: AllExceptionsFilter },
  ],
})
export class AppModule {}
