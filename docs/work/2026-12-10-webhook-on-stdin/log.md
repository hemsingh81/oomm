# Log: 2026-12-10-webhook-on-stdin

Appended by `.oomm/oomm.sh`, never edited by hand. Git merges this file with the `union`
driver (see `.gitattributes`), so rows added on different branches never conflict. Times are UTC.

| When (UTC) | Phase | Note | Who |
|------------|-------|------|-----|
| 2026-12-10T07:45Z | requirement | Work item created (bug). | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-10T07:46Z | requirement | Bug reproduced from the code: webhook address passed as curl's argument (notify.sh:80). Next: plan. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-10T07:46Z | plan | Waiting on: tech-lead: approve plan | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-10T07:47Z | plan | Approved by Hem Singh <hemsingh81@gmail.com>: "Approve the plan". Next: implement. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-10T07:48Z | implement | notify.sh sends the address via curl -K -; reports 44/0 (new check failed before the fix). Next: review. | Hem Singh <hemsingh81@gmail.com> |
