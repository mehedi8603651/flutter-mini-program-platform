import 'package:mini_program_ui/mini_program_ui.dart';

MpNode buildMpRewardsCenterHome() {
  return MpColumn(
    children: <MpNode>[
      MpHeading('Mp Rewards Center'),
      MpText(
        'Auth, backend, and paged list coverage from Mp JSON.',
        style: const MpTextStyle(color: '{{state.rewards.accent}}'),
      ),
      MpSizedBox(height: 16),
      MpAuthBuilder(
        loading: MpText('Checking reward session...'),
        signedOut: MpCard(
          child: MpColumn(
            children: <MpNode>[
              MpHeading('Publisher account'),
              MpText('Sign in to unlock Mp rewards.'),
              MpPrimaryButton(
                label: 'Sign in with email',
                onPressed: MpAuth.showEmailAuth(),
              ),
            ],
          ),
        ),
        signedIn: MpCard(
          child: MpColumn(
            children: <MpNode>[
              MpText('Signed in as {{auth.user.email}}'),
              MpSecondaryButton(label: 'Sign out', onPressed: MpAuth.signOut()),
            ],
          ),
        ),
        error: MpText('{{auth.message}}'),
      ),
      MpSizedBox(height: 16),
      MpBackendBuilder(
        requestId: 'home',
        endpoint: 'home/bootstrap',
        cacheTtlSeconds: 30,
        loading: MpText('Loading reward summary...'),
        error: MpText('{{backend.home.message}}'),
        empty: MpText('No reward summary is available.'),
        child: MpCard(
          child: MpColumn(
            children: <MpNode>[
              MpHeading('{{backend.home.data.title}}'),
              MpText('{{backend.home.data.message}}'),
              MpText('Member: {{backend.home.data.user.name}}'),
            ],
          ),
        ),
      ),
      MpSizedBox(height: 16),
      MpLazy.chunk(
        id: 'rewards_chunk',
        itemsState: 'rewards.items',
        cursorState: 'rewards.next_cursor',
        hasMoreState: 'rewards.has_more',
        statusState: 'rewards.status',
        cacheKeyPrefix: 'rewards_chunk',
        ttl: const Duration(seconds: 30),
        placeholder: MpText('Loading rewards...'),
        loadingMore: MpText('Loading more rewards...'),
        error: MpText('Rewards failed to load.'),
        empty: MpText('No Mp rewards yet.'),
        end: MpText('No more Mp rewards.'),
        itemTemplate: MpCard(
          child: MpColumn(
            children: <MpNode>[
              MpHeading('{{item.title}}'),
              MpText('{{item.description}}'),
              MpText('Sort index: {{item.sortIndex}}'),
            ],
          ),
        ),
        initialActions: <MpAction>[
          MpBackend.loadMore(
            requestId: 'rewards',
            endpoint: 'coupons/page',
            limit: 1,
            cacheTtlSeconds: 30,
          ),
        ],
        loadMoreActions: <MpAction>[
          MpBackend.loadMore(
            requestId: 'rewards',
            endpoint: 'coupons/page',
            limit: 1,
            cacheTtlSeconds: 30,
          ),
        ],
        loadMore: MpSecondaryButton(
          label: 'Load more rewards',
          onPressed: MpLazy.loadMore(id: 'rewards_chunk'),
        ),
      ),
    ],
  );
}
