// Everything that names who runs Cliffhang lives here, so it only has to be filled in once.
// Items in [square brackets] still need real details before launch (see docs/04-KEYS-CHECKLIST.md).
export const site = {
  name: "Cliffhang",
  tagline: "Real stories, fair price.",
  url: "https://cliffhang-app.vercel.app",
  playStoreUrl: "https://play.google.com/store/apps/details?id=com.cliffhang.app",
  packageName: "com.cliffhang.app",

  operator: "[Business or owner name]",
  address: "[Full postal address], Surat, Gujarat, India",
  supportEmail: "[support email]",
  privacyEmail: "[privacy email, can be the same as support]",

  grievanceOfficer: {
    name: "[Grievance officer name]",
    designation: "Grievance Officer",
    email: "[grievance email]",
    address: "[Full postal address], Surat, Gujarat, India",
  },

  effectiveDate: "15 December 2026",
  jurisdiction: "Surat, Gujarat",

  passes: [
    { name: "Weekly pass", days: 7, price: "₹49" },
    { name: "Monthly pass", days: 30, price: "₹149" },
  ],
  coins: { perAd: 20, perCheckin: 20, day7: 100, unlockCost: 20, monthlyUnlockCap: 10, freeEpisodes: 10 },
};

export const policies = [
  { href: "/privacy", title: "Privacy Policy" },
  { href: "/terms", title: "Terms of Use" },
  { href: "/refunds", title: "Refund and Cancellation Policy" },
  { href: "/coins-and-passes", title: "Coins, Rewards and Passes" },
  { href: "/content-ratings", title: "Content Ratings and Parental Controls" },
  { href: "/delete-account", title: "Delete Your Account and Data" },
  { href: "/grievance", title: "Grievance Redressal" },
  { href: "/contact", title: "Contact Us" },
];
