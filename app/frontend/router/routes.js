// app/frontend/router/routes.js
export default [
  {
    path: '/',
    name: 'Dashboard',
    component: () => import('../pages/Dashboard.vue'),
  },
  {
    path: '/contacts',
    name: 'Contacts',
    component: () => import('../pages/modules/ContactsPage.vue'),
  },
  {
    path: '/crm',
    name: 'Crm',
    component: () => import('../pages/modules/CrmPage.vue'),
  },
  {
    path: '/properties',
    name: 'Properties',
    component: () => import('../pages/modules/PropertiesPage.vue'),
  },
  {
    path: '/companies',
    name: 'Companies',
    component: () => import('../pages/modules/CompaniesPage.vue'),
  },
  {
    path: '/companies/:id',
    name: 'CompanyShow',
    component: () => import('../pages/modules/CompanyShowPage.vue'),
    props: true,
  },
  {
    path: '/budget',
    name: 'Budget',
    component: () => import('../pages/modules/BudgetPage.vue'),
  },
  {
    path: '/languages',
    name: 'Languages',
    component: () => import('../pages/modules/LanguagesPage.vue'),
  },
  {
    path: '/agenda',
    name: 'Agenda',
    component: () => import('../pages/modules/AgendaPage.vue'),
  },
  {
    path: '/passwords',
    name: 'Passwords',
    component: () => import('../pages/modules/PasswordsPage.vue'),
  },
  {
    path: '/profile',
    name: 'Profile',
    component: () => import('../pages/modules/ProfilePage.vue'),
  },
  {
    path: '/health',
    name: 'Health',
    component: () => import('../pages/modules/HealthPage.vue'),
  },
  {
    path: '/subscriptions',
    name: 'Subscriptions',
    component: () => import('../pages/modules/SubscriptionsPage.vue'),
  },
  {
    path: '/insurances',
    name: 'Insurances',
    component: () => import('../pages/modules/InsurancesPage.vue'),
  },
  {
    path: '/insurances/:id',
    name: 'InsuranceShow',
    component: () => import('../pages/modules/InsuranceShowPage.vue'),
  },
  {
    path: '/vehicles',
    name: 'Vehicles',
    component: () => import('../pages/modules/VehiclesPage.vue'),
  },
  {
    path: '/vehicles/:id',
    name: 'VehicleShow',
    component: () => import('../pages/modules/VehicleShowPage.vue'),
  },
  {
    path: '/warranties',
    name: 'Warranties',
    component: () => import('../pages/modules/WarrantiesPage.vue'),
  },
  {
    path: '/loans',
    name: 'Loans',
    component: () => import('../pages/modules/LoansPage.vue'),
  },
  {
    path: '/prospects',
    name: 'Prospects',
    component: () => import('../pages/modules/ProspectsPage.vue'),
  },
  {
    path: '/shopping',
    name: 'Shopping',
    component: () => import('../pages/modules/ShoppingPage.vue'),
  },
  {
    path: '/mails',
    name: 'Mails',
    component: () => import('../pages/modules/MailsPage.vue'),
  },
  {
    path: '/reminders',
    name: 'Reminders',
    component: () => import('../pages/modules/RemindersPage.vue'),
  },
  {
    path: '/sms',
    name: 'Sms',
    component: () => import('../pages/modules/SmsPage.vue'),
  },
  {
    path: '/notes',
    name: 'Notes',
    component: () => import('../pages/modules/NotesPage.vue'),
  },
  {
    path: '/useful-sites',
    name: 'UsefulSites',
    component: () => import('../pages/modules/UsefulSitesPage.vue'),
  },
  {
    path: '/projects',
    name: 'Projects',
    component: () => import('../pages/modules/ProjectsPage.vue'),
  },
  {
    path: '/projects/:id',
    name: 'ProjectShow',
    component: () => import('../pages/modules/ProjectShowPage.vue'),
  },
  {
    path: '/cv',
    name: 'CV',
    component: () => import('../pages/modules/CVPage.vue'),
  },
  {
    path: '/documents',
    name: 'Documents',
    component: () => import('../pages/modules/DocumentsPage.vue'),
  },
  {
    path: '/letters/:id?',
    name: 'Letters',
    component: () => import('../pages/modules/LettersPage.vue'),
  },
  {
    path: '/scripts',
    name: 'Scripts',
    component: () => import('../pages/modules/ScriptsPage.vue'),
  },
  {
    path: '/scripts/:id',
    name: 'ScriptShow',
    component: () => import('../pages/modules/ScriptShowPage.vue'),
  },
  {
    path: '/transfer',
    name: 'Transfer',
    component: () => import('../pages/modules/TransferPage.vue'),
  },
  {
    path: '/downloader',
    name: 'Downloader',
    component: () => import('../pages/modules/DownloaderPage.vue'),
  },
  {
    path: '/downloader/folders/:id',
    name: 'DownloaderFolder',
    component: () => import('../pages/modules/DownloaderFolderPage.vue'),
  },
  {
    path: '/meetings',
    name: 'Meetings',
    component: () => import('../pages/modules/MeetingsPage.vue'),
  },
  {
    path: '/meetings/record',
    name: 'MeetingRecord',
    component: () => import('../pages/modules/MeetingRecordPage.vue'),
  },
  {
    path: '/meetings/:id',
    name: 'MeetingShow',
    component: () => import('../pages/modules/MeetingShowPage.vue'),
    props: true,
  },
  {
    path: '/trips',
    name: 'Trips',
    component: () => import('../pages/modules/TripsPage.vue'),
  },
  {
    path: '/trips/:id',
    name: 'TripShow',
    component: () => import('../pages/modules/TripShowPage.vue'),
    props: true,
  },
  {
    path: '/sentinelle/:domainKey?',
    name: 'Sentinelle',
    component: () => import('../pages/modules/SentinellePage.vue'),
    props: true,
  },
  {
    path: '/sentinelle/:domainKey/:monday',
    name: 'SentinelleWeek',
    component: () => import('../pages/modules/SentinelleWeekPage.vue'),
    props: true,
  },
  {
    path: '/tools/:tab?',
    name: 'Tools',
    component: () => import('../pages/modules/ToolsPage.vue'),
    props: true,
  },
  {
    path: '/reports/:id?',
    name: 'Reports',
    component: () => import('../pages/modules/ReportsPage.vue'),
    props: true,
  },
  {
    path: '/alfred',
    name: 'Alfred',
    component: () => import('../pages/modules/AlfredPage.vue'),
  },
  {
    path: '/:pathMatch(.*)*',
    name: 'NotFound',
    component: () => import('../pages/NotFound.vue'),
  },
]
