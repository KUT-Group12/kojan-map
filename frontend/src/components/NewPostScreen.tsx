import { apiFetch } from '@/lib/apiFetch';
import { useState, useRef } from 'react';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from './ui/dialog';
import { Button } from './ui/button';
import { Input } from './ui/input';
import { Textarea } from './ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from './ui/select';
import { Label } from './ui/label';
import { Upload } from 'lucide-react';
import { User, Business, Genre } from '../types';
import { toast } from 'sonner';
import { ImageWithFallback } from './figma/ImageWithFallback';
import { getStoredJWT } from '../lib/auth';
import { API_BASE_URL } from '../lib/apiBaseUrl';

interface CreatePinModalProps {
  user: User;
  businessData?: Business;
  genres: Genre[];
  onClose: () => void;
  onCreate: (pin: {
    latitude: number;
    longitude: number;
    title: string;
    text: string;
    genre: Genre;
    images: string[];
    postId?: number;
    placeId?: number;
  }) => void;
  initialLatitude?: number;
  initialLongitude?: number;
  targetPlaceId?: number; // ★追加
}

export function NewPostScreen({
  user,
  businessData,
  genres,
  onClose,
  onCreate,
  initialLatitude,
  initialLongitude,
  targetPlaceId, // ★追加
}: CreatePinModalProps) {
  const [title, setTitle] = useState('');
  const [text, setText] = useState('');
  /* デフォルトジャンルを「その他」に設定 */
  const [selectedGenreId, setSelectedGenreId] = useState<string>(() => {
    // genresの中から "other" または "その他" を探す
    const other = genres.find(
      (g) =>
        (g.genreName as string) === 'other' ||
        (g.genreName as string) === 'Others' ||
        (g.genreName as string) === 'その他'
    );
    return other ? other.genreId.toString() : genres[0]?.genreId?.toString() || '';
  });
  // const [selectedGenreId, setSelectedGenreId] = useState<string>(
  //   genres[0]?.genreId?.toString() || ''
  // );
  const selectedGenre = genres.find((g) => g.genreId.toString() === selectedGenreId) || null;

  // 初期値の優先順位を設定（引数があればそれを使い、なければデフォルト値を設定）
  const [latitude, setLatitude] = useState(String(initialLatitude ?? 33.6071));
  const [longitude, setLongitude] = useState(String(initialLongitude ?? 133.6822));
  const [images, setImages] = useState<string[]>([]);

  const fileInputRef = useRef<HTMLInputElement>(null);

  // ジャンル名の日本語変換マップ
  const genreNameMap: Record<string, string> = {
    food: 'グルメ',
    event: 'イベント',
    scene: '景色',
    store: 'お店',
    emergency: '緊急情報',
    other: 'その他',
  };

  // ファイルをBase64に変換するユーティリティ
  const fileToBase64 = (file: File): Promise<string> => {
    return new Promise((resolve, reject) => {
      const reader = new FileReader();
      reader.readAsDataURL(file);
      reader.onload = () => resolve(reader.result as string);
      reader.onerror = (error) => reject(error);
    });
  };

  const handleFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const files = e.target.files;
    if (!files) return;

    const newImages: string[] = [];
    for (const file of Array.from(files)) {
      try {
        const base64 = await fileToBase64(file);
        newImages.push(base64);
      } catch (error) {
        console.error('ファイルの読み込みに失敗しました', error);
      }
    }

    setImages((prev) => [...prev, ...newImages]);
    e.target.value = ''; // 同じファイルを再度選択できるようにリセット
  };

  const triggerFileInput = () => {
    fileInputRef.current?.click();
  };

  const handleRemoveImage = (index: number) => {
    setImages(images.filter((_, i) => i !== index));
  };

  /* バックエンドあり */
  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    // バリデーション
    if (!title.trim()) {
      toast.error('タイトルを入力してください');
      return;
    }
    if (title.length > 50) {
      toast.error('タイトルは50文字以内で入力してください');
      return;
    }
    try {
      // 1. バックエンドと繋げる
      const lat = parseFloat(latitude);
      const lng = parseFloat(longitude);
      const token = getStoredJWT();
      if (!token) {
        toast.error('ログインが必要です');
        return;
      }
      const response = await apiFetch(`${API_BASE_URL}/api/posts`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${token}`,
        },
        body: JSON.stringify({
          title: title,
          description: text, // バックエンド仕様に合わせてdescription
          latitude: lat,
          longitude: lng,
          genre: selectedGenre ? selectedGenre.genreName : '', // 英語名で送信
          images: images,
          placeId: targetPlaceId, // ★追加: 既存の場所IDがあれば送信
        }),
      });

      if (!response.ok) throw new Error('サーバーへの投稿に失敗しました');

      const data = await response.json();

      // 2. コンポーネントの呼び出し
      await onCreate({
        latitude: lat,
        longitude: lng,
        title,
        text,
        genre: selectedGenre,
        images,
        postId: data.postId,
        placeId: data.placeId,
      });

      toast.success('投稿しました！');
      onClose();
    } catch (error) {
      console.error('投稿エラー:', error);
      toast.error('投稿に失敗しました。サーバーが起動しているか確認してください。');
    }
  };

  return (
    <Dialog open={true} onOpenChange={onClose}>
      <DialogContent className="max-w-2xl max-h-[90vh] overflow-y-auto">
        <DialogHeader>
          <DialogTitle>新規投稿</DialogTitle>
          <DialogDescription className="sr-only">新しいピン投稿を作成します</DialogDescription>
        </DialogHeader>

        <form onSubmit={handleSubmit} className="space-y-4" data-testid="new-post-form">
          {/* タイトル入力 */}
          <div>
            <Label htmlFor="title">タイトル *</Label>
            <span
              className={`text-[10px] ${title.length > 50 ? 'text-red-500 font-bold' : 'text-slate-400'}`}
            >
              {title.length} / 50文字
            </span>
            <Input
              id="title"
              data-testid="post-title"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="投稿のタイトルを入力"
              required
            />
          </div>

          {/* 説明入力 */}
          <div>
            <Label htmlFor="text">説明 *</Label>
            <Textarea
              id="text"
              data-testid="post-description"
              value={text}
              onChange={(e) => setText(e.target.value)}
              placeholder="詳しい説明を入力してください"
              rows={4}
              required
            />
          </div>

          {/* ジャンル選択 */}
          <div>
            <Label htmlFor="genre">ジャンル *</Label>
            <Select
              value={selectedGenreId}
              onValueChange={(id) => setSelectedGenreId(id)}
              disabled={genres.length === 0}
            >
              <SelectTrigger id="genre" data-testid="genre-select">
                <SelectValue
                  placeholder={genres.length === 0 ? 'ジャンルがありません' : 'ジャンルを選択'}
                />
              </SelectTrigger>
              <SelectContent>
                {/* 5. DBから取得した genres を回す */}
                {genres.map((g) => (
                  <SelectItem key={g.genreId} value={g.genreId.toString()}>
                    <div className="flex items-center gap-2">
                      <div className="w-2 h-2 rounded-full" style={{ backgroundColor: g.color }} />
                      {genreNameMap[g.genreName] ?? g.genreName}
                    </div>
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>

          {/* 位置情報入力 */}
          <div className="grid grid-cols-2 gap-4">
            <div>
              <Label htmlFor="latitude">緯度 *</Label>
              <Input
                id="latitude"
                type="number"
                step="0.0001"
                value={latitude}
                onChange={(e) => setLatitude(e.target.value)}
                placeholder="33.6071"
                required
              />
            </div>
            <div>
              <Label htmlFor="longitude">経度 *</Label>
              <Input
                id="longitude"
                type="number"
                step="0.0001"
                value={longitude}
                onChange={(e) => setLongitude(e.target.value)}
                placeholder="133.6822"
                required
              />
            </div>
          </div>

          {/* 画像アップロード */}
          <div>
            <Label>画像（任意）</Label>
            <div className="mt-2 space-y-2">
              <input
                type="file"
                ref={fileInputRef}
                onChange={handleFileChange}
                accept="image/*"
                multiple
                className="hidden"
                data-testid="file-input"
              />

              {images.length > 0 && (
                <div className="grid grid-cols-3 gap-2 mb-2">
                  {images.map((image, index) => (
                    <div key={index} className="relative group">
                      <ImageWithFallback
                        src={image}
                        alt={`投稿画像 ${index + 1}`}
                        className="w-full h-24 object-cover rounded-lg"
                      />
                      <button
                        type="button"
                        onClick={() => handleRemoveImage(index)}
                        className="absolute top-1 right-1 bg-red-500 text-white rounded-full w-6 h-6 flex items-center justify-center opacity-0 group-hover:opacity-100 transition-opacity"
                        aria-label={`画像 ${index + 1} を削除`}
                      >
                        ×
                      </button>
                    </div>
                  ))}
                </div>
              )}

              <Button type="button" variant="outline" onClick={triggerFileInput} className="w-full">
                <Upload className="w-4 h-4 mr-2" />
                画像をアップロード
              </Button>
            </div>
          </div>

          {/* ユーザーロールに応じた表示 */}
          {user.role === 'business' ? (
            <div className="bg-blue-50 border border-blue-200 rounded-lg p-3">
              <p className="text-sm text-blue-800">
                事業者名「{businessData?.businessName || user?.fromName || '（未設定）'}
                」として投稿されます
              </p>
            </div>
          ) : (
            <div className="bg-gray-50 border border-gray-200 rounded-lg p-3">
              <p className="text-sm text-gray-600">一般ユーザーの投稿は匿名で表示されます</p>
            </div>
          )}

          <div className="flex space-x-2 pt-4">
            <Button type="submit" className="flex-1" data-testid="submit-post">
              投稿する
            </Button>
          </div>
        </form>
      </DialogContent>
    </Dialog>
  );
}
