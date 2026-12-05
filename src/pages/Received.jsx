import { useCallback, useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { PartyPopper } from 'lucide-react'
import EmptyState from '../components/EmptyState.jsx'
import ReceivedList from '../components/ReceivedList.jsx'
import { PageLoader } from '../components/AppLayout.jsx'
import { useSupabase } from '../lib/supabase.jsx'
import { useProfile } from '../lib/profile.jsx'
import { useToast, errorMessage } from '../lib/toast.jsx'
import { listReceived, unmarkGifted } from '../lib/api.js'

export default function Received() {
  const sb = useSupabase()
  const toast = useToast()
  const { profile } = useProfile()
  const [gifts, setGifts] = useState(null)

  const load = useCallback(async () => {
    try {
      setGifts(await listReceived(sb, profile.id))
    } catch (err) {
      toast(errorMessage(err), 'error')
      setGifts([])
    }
  }, [sb, profile.id, toast])

  useEffect(() => {
    load()
  }, [load])

  async function handleUndo(gift) {
    if (!window.confirm(`Put “${gift.title}” back on your wishlist?`)) return
    try {
      await unmarkGifted(sb, gift.id)
      setGifts((list) => list.filter((g) => g.id !== gift.id))
      toast('Back on your wishlist')
    } catch (err) {
      toast(errorMessage(err), 'error')
    }
  }

  return (
    <>
      <section className="page-head">
        <div>
          <p className="eyebrow">Gifts I received</p>
          <h1 className="page-title">From your friends, with love</h1>
          <p className="page-sub">
            Wishes that came true. Your friends can see this list too.
            {gifts?.length > 0 && <> {gifts.length} so far.</>}
          </p>
        </div>
      </section>

      {gifts === null ? (
        <PageLoader />
      ) : gifts.length === 0 ? (
        <EmptyState
          icon={PartyPopper}
          title="No gifts here yet"
          action={
            <Link to="/app/wishlist" className="btn btn--primary">
              Go to my wishlist
            </Link>
          }
        >
          When a friend gives you one of your wishes, press “Gifted” on it and choose who gave it. It
          moves here.
        </EmptyState>
      ) : (
        <ReceivedList gifts={gifts} onUndo={handleUndo} />
      )}
    </>
  )
}
