import { apiFetch } from '@/lib/apiFetch';
import { useState } from 'react';
import { getStoredJWT } from '../lib/auth';
import { API_BASE_URL } from '../lib/apiBaseUrl';
import { Trash2, Loader2 } from 'lucide-react';
import { Button } from './ui/button';
import { toast } from 'sonner';

interface SelectPostDeletionProps {
  postId: number;
  onDelete: (postId: number) => void;
  onClose: () => void;
}

export function SelectPostDeletion({ postId, onDelete, onClose }: SelectPostDeletionProps) {
  const [isDeleting, setIsDeleting] = useState(false);
  const handleDelete = async () => {
    /*
    if (confirm('この投稿を削除してもよろしいですか？')) {
      onDelete(postId);
      toast.success('投稿を削除しました');
      onClose();
    }*/
    if (!confirm('この投稿を削除してもよろしいですか？')) {
      return;
    }
    setIsDeleting(true);

    try {
      const token = getStoredJWT();
      if (!token) {
        toast.error('認証情報がありません。再度ログインしてください。');
        return;
      }

      // 2. バックエンドAPI呼び出し
      const response = await apiFetch(`${API_BASE_URL}/api/posts`, {
        method: 'DELETE',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${token}`,
        },
        body: JSON.stringify({
          postId: postId,
        }),
      });

      if (!response.ok) {
        throw new Error('削除処理に失敗しました');
      }

      // レスポンス: { "message": "post deleted" }
      await response.json();

      // 3. 成功時の処理
      toast.success('投稿を削除しました');
      onDelete(postId); // 親コンポーネントのリストから消去させるコールバック
      onClose();
    } catch (error) {
      console.error('Delete error:', error);
      toast.error('削除中にエラーが発生しました');
    } finally {
      setIsDeleting(false);
    }
  };

  return (
    <Button onClick={handleDelete} variant="destructive" disabled={isDeleting}>
      {/*
      <Trash2 className="w-4 h-4 mr-2" />
      削除*/}
      {isDeleting ? (
        <>
          <Loader2 className="w-4 h-4 mr-2 animate-spin" />
          削除中...
        </>
      ) : (
        <>
          <Trash2 className="w-4 h-4 mr-2" />
          削除
        </>
      )}
    </Button>
  );
}
